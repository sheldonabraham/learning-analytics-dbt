# learning-analytics-dbt

A production-style dbt project on the Open University Learning Analytics Dataset (OULAD): 22 module presentations, 32,593 enrolments and about 10.6 million rows of daily VLE clicks. It builds a tested Kimball star schema, with an SCD type 2 learner dimension and a semantic layer of metric definitions, to answer one question: **which early signs of engagement predict whether a learner withdraws, passes or fails?** That is the question any online learning or upskilling platform asks about its own learners.

Built with dbt Core and DuckDB, so anyone can clone it and run it locally for free. Every pull request runs `dbt build` in GitHub Actions.

## Lineage and star schema

![dbt lineage graph](docs/images/lineage.png)

The full graph from `dbt docs`: sources (green) through staging, intermediate and marts to the semantic models and metrics (pink). A generated text version that GitHub renders is in [docs/lineage.md](docs/lineage.md).

```mermaid
erDiagram
    dim_learner ||--o{ fct_enrolments : "learner_key"
    dim_learner ||--o{ fct_assessment_submissions : "learner_key"
    dim_learner ||--o{ fct_daily_learning_activity : "learner_key"
    dim_module_presentation ||--o{ fct_enrolments : "module_presentation_key"
    dim_module_presentation ||--o{ fct_assessment_submissions : "module_presentation_key"
    dim_module_presentation ||--o{ fct_daily_learning_activity : "module_presentation_key"
    dim_assessment ||--o{ fct_assessment_submissions : "assessment_key"
    dim_learning_material ||--o{ fct_daily_learning_activity : "learning_material_key"
    dim_date ||--o{ fct_enrolments : "presentation_start_date"
    dim_date ||--o{ fct_assessment_submissions : "submitted_date"
    dim_date ||--o{ fct_daily_learning_activity : "activity_date"

    fct_enrolments {
        string module_presentation_key FK
        string learner_key FK
        string final_result
        boolean is_registered_on_day_28
        int active_days_first_4_weeks
        int assessments_submitted_by_day_27
    }
    fct_assessment_submissions {
        string assessment_key FK
        string learner_key FK
        int score
        int days_late
        boolean is_on_time
    }
    fct_daily_learning_activity {
        string learning_material_key FK
        string learner_key FK
        date activity_date
        int clicks
        int source_row_count
    }
    dim_learner {
        string learner_key PK
        int learner_id
        date valid_from
        date valid_to
        boolean is_current
    }
```

## Layers

| Layer | Models | Materialised as | What it does |
| --- | --- | --- | --- |
| Staging | 7 `stg_oulad__*` | views | One per CSV: rename, cast, turn `?` into null, standardise `imd_band`. Nothing else. |
| Intermediate | `int_presentation_calendar`, `int_learner_versions`, `int_enrolment_learner_version`, `int_learner_weekly_engagement` | views | Reusable logic: real dates for day offsets, SCD2 versioning, weekly engagement |
| Marts | 5 dimensions, 3 facts | tables | The star schema |
| Metrics | 7 semantic models, 13 metrics | YAML | MetricFlow definitions of completion rate, withdrawal rate and the rest |

## Design decisions

**Grains.**

| Model | Type | One row per |
| --- | --- | --- |
| `fct_enrolments` | accumulating snapshot | learner per module presentation, with milestones (registered, first click, first submission, unregistered), outcome and early-engagement measures |
| `fct_assessment_submissions` | transaction | learner per assessment submitted |
| `fct_daily_learning_activity` | periodic | learner per learning material per day with clicks |
| `dim_learner` | SCD type 2 | learner per version of their attributes |

**Repeated VLE rows are summed, not dropped.** The source has many rows for the same learner, material and day; some are exact copies and some have different click counts. 3,810,465 source rows collapse into 1,614,505 fact rows, so 2,195,960 rows are repeats. The fact sums them and keeps `source_row_count`, so total clicks still equal the source (a singular test checks this).

**SCD2 on the learner, rebuilt from history.** OULAD records learner attributes once per enrolment, so a learner who studies again can appear with different values. `int_learner_versions` orders each learner's enrolments by presentation start date and starts a new version only when a tracked attribute changes. To be honest about it: this is SCD2 *rebuilt* from historical data, so `valid_from` is the date the OU recorded a value, not when it really changed. In this data only `age_band` and `studied_credits` ever change, and 1,180 learners have more than one version. Facts join to the version valid on the presentation start date, through one model (`int_enrolment_learner_version`). For comparison, a dbt **snapshot** of a small hand-edited file shows the other way to build SCD2, capturing changes as they happen: see [docs/snapshot_demo.md](docs/snapshot_demo.md).

**`previous_attempts` is on the enrolment, not the learner.** It counts earlier attempts at *that module*, so it can go down between a learner's enrolments.

**Missing exam dates are imputed, as the dataset documents.** The OULAD description says a missing final exam date means the exam is at the end of the last presentation week, so `dim_assessment` sets those due days to the presentation length and flags them with `is_due_day_imputed`. That affects 11 exams and 2,865 submissions. A further 1,909 submissions are banked (a result carried over from an earlier presentation), so they have no lateness.

**Fan-out is prevented and tested.** Every input to a fact is aggregated to the fact's grain before joining. Each fact has a unique test on its grain and a row-count or total check against staging (`dbt_utils.equal_rowcount`, singular tests on clicks), so a join that multiplied rows would fail the build.

**Leakage guard.** A learner who leaves in week 2 cannot click in week 3, so "low early engagement" partly measures withdrawal itself. `fct_enrolments.is_registered_on_day_28` lets every comparison of early engagement with outcomes use only learners who were still registered for the whole window. Finding 1 shows how much this matters.

## Tests

The full-data `dbt build` runs 260 data tests and 2 unit tests, alongside 19 models, 1 seed and 1 snapshot: 256 tests pass, the 2 unit tests pass, and 4 tests warn on known source issues.

- **Generic:** `unique` and `not_null` on every key; `relationships` from every fact key to its dimension; `accepted_values` on final results and assessment types; ranges on scores, clicks and weights.
- **SCD2:** one current version per learner, no overlapping validity periods, every enrolment matched to exactly one version.
- **Fan-out:** unique grains and row counts or totals checked against staging for every fact.
- **Unit tests (2):** the weighted score and lateness logic in `fct_assessment_submissions`, and the SCD2 versioning in `int_learner_versions` (no change, a change, same-day enrolments, nulls, three versions).
- **Known source issues are `warn`, not `error`:** they are real features of the data, documented in the YAML:

  | Warn test | Rows | What it found |
  | --- | ---: | --- |
  | `assert_submissions_not_after_unregistration` | 588 | submissions dated after the learner unregistered |
  | `assert_withdrawn_results_have_unregistration` | 93 | final result Withdrawn but no unregistration day |
  | `assert_fail_results_have_no_unregistration` | 9 | final result Fail but an unregistration day |
  | `assert_learner_attributes_agree_on_same_start_date` | 1 | one learner with two age bands on the same day |

CI runs the whole build on a one-module sample (`data/sample/`, module AAA) on every pull request, and `main` only accepts a pull request whose check passes.

## Findings

All engagement findings use only enrolments still registered on day 28, unless stated. Queries are in [analyses/](analyses/), and results are in [docs/findings_results.md](docs/findings_results.md), written by `scripts/run_findings.py`.

**1. More early activity, fewer withdrawals, but less strongly than it first looks.** Withdrawal rate by the number of days a learner was active in the VLE in days 0 to 27:

| Active days, days 0 to 27 | Enrolments (registered on day 28) | Withdrawal rate | Withdrawal rate over all enrolments (leaky) |
| --- | ---: | ---: | ---: |
| 0 | 1,249 | 24.3% | 79.9% |
| 1-5 | 6,574 | 21.9% | 32.4% |
| 6-12 | 9,677 | 19.7% | 23.1% |
| 13+ | 10,053 | 14.7% | 15.7% |

Without the leakage guard, 79.9% of learners with no early activity withdraw. But most of them had already left: among those still registered on day 28, it is 24.3%. The real signal is the steady fall from 24.3% to 14.7%.

**2. Inactive learners who stay mostly fail.** For the same learners, by final result:

| Active days, days 0 to 27 | Distinction | Pass | Fail | Withdrawn |
| --- | ---: | ---: | ---: | ---: |
| 0 | 2.4% | 16.2% | 57.1% | 24.3% |
| 1-5 | 6.4% | 34.9% | 36.8% | 21.9% |
| 6-12 | 9.1% | 45.6% | 25.5% | 19.7% |
| 13+ | 16.8% | 54.2% | 14.3% | 14.7% |

Early inactivity predicts failing far more than withdrawing: 57.1% of learners with no activity in the first four weeks fail, against 14.3% of the most active.

**3. Submitting an assessment in the first four weeks is the clearest signal.** In the 16 module presentations with an assessment due by day 27 (learners registered on day 28):

| Submitted by day 27 | Enrolments | Completion rate | Fail | Withdrawn |
| --- | ---: | ---: | ---: | ---: |
| At least one | 19,594 | 60.3% | 22.0% | 17.7% |
| None | 2,968 | 13.5% | 48.5% | 38.0% |

**4. Half of all withdrawals happen after the first four weeks**, when these signals are already available:

| When withdrawn | Withdrawn enrolments | Share |
| --- | ---: | ---: |
| Before the presentation starts | 2,676 | 26.3% |
| Days 0 to 27 | 2,356 | 23.2% |
| Day 28 or later | 5,031 | 49.5% |
| No unregistration day recorded | 93 | 0.9% |

So an early-warning flag built on activity and first submissions in weeks 0 to 3 would come in time for about half of the learners who go on to withdraw, as well as for the inactive learners who stay and fail. These are associations, not causes: learners who are less engaged may differ in other ways.

## Metrics

Metrics are defined once in [models/marts/metrics/](models/marts/metrics/), with descriptions written so a person or an AI agent can use them correctly: completion rate, withdrawal rate, average assessment score, on-time submission rate and active learners. They can be queried locally with MetricFlow (see `requirements-dev.txt`).

Example: finding 1 from the semantic layer.

```powershell
mf query --metrics withdrawal_rate,enrolments --group-by enrolment__early_active_days_band --where "{{ Dimension('enrolment__is_registered_on_day_28') }}"
```

```
enrolment__early_active_days_band      withdrawal_rate    enrolments
-----------------------------------  -----------------  ------------
13+                                           0.146623         10053
1-5                                           0.218588          6574
6-12                                          0.197272          9677
0                                             0.243395          1249
```

## How I used AI

Built with Claude Code. I owned the design: Claude Code proposed each model's grain and keys, and I approved or changed them before any SQL was written, then reviewed every model by hand. Mistakes it made, and how they were caught, are in [AI_DEVELOPMENT_LOG.md](AI_DEVELOPMENT_LOG.md).

## How to run it

Needs Python 3.12 and Git.

```powershell
git clone https://github.com/sheldonabraham/learning-analytics-dbt.git
cd learning-analytics-dbt
py -3.12 -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
dbt deps
```

Run on the committed sample (one module, a few seconds):

```powershell
dbt build --target ci --vars "{oulad_data_path: data/sample}"
```

Run on the full data: download OULAD (link below), put the seven CSVs in `data/raw/`, then:

```powershell
dbt build
python scripts/run_findings.py
dbt docs generate
dbt docs serve
```

`profiles.yml` is in the repo root, so no setup in your home folder is needed.

## Dataset

Kuzilek, J., Hlosta, M. and Zdrahal, Z. (2017) "Open University Learning Analytics dataset", *Scientific Data* 4, 170171. Licensed under CC-BY 4.0. Available from the OU Analyse open dataset page: https://analyse.kmi.open.ac.uk/open_dataset
