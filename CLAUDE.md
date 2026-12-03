# Learning Analytics dbt Project: Build Brief

Save this file as `CLAUDE.md` in the root of the new repo so Claude Code reads it at the start of every session.

## Goal

Build a production-style dbt project on real learning data that Sheldon can explain line by line at interview. It is the evidence for analytics engineering roles (first target: Multiverse, Analytics Engineer). It should show dbt models, tests, docs, Kimball dimensional modelling (including one slowly changing dimension), metric definitions, Git branches with pull requests, and CI.

The business question: **which early signs of engagement predict whether a learner withdraws, passes or fails a course?** This is the same question an upskilling platform asks about its own learners.

## Ground rules for Claude Code

- Sheldon owns the design. Before writing a model, state its grain (what one row means) and its keys, and wait for his OK.
- Explain every model in plain English after writing it. No model is merged until Sheldon can explain the grain, the joins and every test.
- Flag any join that could fan out (multiply rows). Add a test that would catch it.
- Never invent results. Every number in the README must come from a query Sheldon has run.
- UK English in docs and README. No em dashes.
- Log every mistake Claude Code makes, and how Sheldon caught it, in `AI_DEVELOPMENT_LOG.md` (template below).

## Stack

- dbt Core (latest 1.x) with the `dbt-duckdb` adapter. It is free, runs locally, and anyone cloning the repo can run it.
- DuckDB as the warehouse. The SQL stays close to Snowflake's, so the adapter can be swapped later.
- Python 3.12 in a virtual environment (`py -3.12 -m venv .venv` on Windows; the machine also has 3.14, which is too new for some dbt packages), `requirements.txt` pinned. CI uses Python 3.12 too.
- Packages: `dbt_utils` (plus `dbt_expectations` if useful).
- Optional stretch: `dbt-metricflow[duckdb]` for querying the metrics locally.
- GitHub repo: `learning-analytics-dbt` (public), with GitHub Actions for CI.

## Data

**Open University Learning Analytics Dataset (OULAD)**, CC-BY 4.0. Download it from the OU Analyse open dataset page (analyse.kmi.open.ac.uk/open_dataset, or the OU Analyse research site). Credit it in the README.

It covers 22 module presentations, 32,593 enrolments (28,785 learners) and about 10.6 million daily VLE click records. There are seven CSVs:

| File | What it holds |
| --- | --- |
| courses.csv | Module presentations and their length in days |
| assessments.csv | Assessments per presentation: type (TMA, CMA, Exam), due day, weight |
| vle.csv | Learning materials in the VLE and their activity type |
| studentInfo.csv | Learner per presentation: demographics, prior attempts, credits, final result |
| studentRegistration.csv | Registration day and unregistration (withdrawal) day |
| studentAssessment.csv | Submissions: day submitted, banked flag, score |
| studentVle.csv | Daily clicks per learner per material (the big one) |

Handling:
- Keep the raw CSVs in `data/raw/` and add that folder to `.gitignore`. Don't commit the 10M-row file.
- Declare the CSVs as dbt **sources** that read the files through dbt-duckdb's `external_location`. Don't make them seeds, because seeds are for small reference tables.
- Make a small sample (one module, for example `AAA`) in `data/sample/` and commit it, so CI can run the full `dbt build` quickly.
- Quirks to handle in staging: `?` used for missing values (for example `imd_band`, scores and dates), `imd_band` written inconsistently (`10-20` and `10-20%`), dates stored as day offsets from the presentation start, and `code_presentation` encoding the year and start month (`2013J` means October 2013).

## Model layers

```
models/
  staging/        stg_oulad__<table>.sql   one per source: rename, cast, clean, nothing else
  intermediate/   int_*.sql                reusable joins and calculations
  marts/
    core/         dim_*.sql, fct_*.sql     the star schema
    metrics/      semantic models and metrics YAML
```

Naming: snake_case, `_id` for keys, `_at`/`_date` for dates, `is_`/`has_` for booleans. Build surrogate keys with `dbt_utils.generate_surrogate_key`.

### Staging (7 models)
One per CSV. Convert `?` to null, cast types, standardise `imd_band`, and derive `presentation_year` and `presentation_start_month` from `code_presentation`.

### Intermediate
- `int_presentation_calendar`: a real start date for each presentation (assume the 1st of February or October), so day offsets can become dates for `dim_date`.
- `int_learner_weekly_engagement`: clicks and active days per learner per presentation per week.

### Marts: the star schema

| Model | Type | Grain (one row per...) |
| --- | --- | --- |
| `dim_learner` | Dimension, **SCD type 2** | learner, per version of their attributes |
| `dim_module_presentation` | Dimension | module presentation |
| `dim_assessment` | Dimension | assessment |
| `dim_learning_material` | Dimension | VLE material |
| `dim_date` | Dimension | calendar day |
| `fct_enrolments` | Fact (accumulating snapshot) | learner per module presentation: registered day, withdrawn day, final result, early-engagement measures |
| `fct_assessment_submissions` | Fact (transaction) | learner per assessment submitted: score, days early or late, weighted score |
| `fct_daily_learning_activity` | Fact (periodic) | learner per material per day: clicks |

**The SCD type 2 in `dim_learner`.** Learners who take several presentations appear more than once in studentInfo, and attributes such as `num_of_prev_attempts`, `studied_credits`, `highest_education` and `imd_band` can change between them. Order each learner's rows by presentation start date and create a new version only when a tracked attribute changes. Add `valid_from`, `valid_to`, `is_current` and a surrogate key. Facts join to the version that was valid at the time. Be honest in the README that this is SCD2 rebuilt from history. As an extra, show the same idea with a dbt **snapshot** on a small changing file you edit by hand, and explain the difference.

## Tests

- Generic tests on every model: `unique` and `not_null` on keys, `relationships` from every fact key to its dimension, and `accepted_values` (for example final_result in Pass, Fail, Withdrawn, Distinction; assessment_type in TMA, CMA, Exam).
- Range tests: score between 0 and 100, clicks of at least 0, assessment weights per presentation adding up to the expected total (check the data first, since exams carry their own weight).
- SCD tests: one `is_current` row per learner, and no overlapping `valid_from`/`valid_to` periods.
- Fan-out tests: row counts of facts match their source grain (for example with `dbt_utils.equal_rowcount` or a custom singular test).
- At least two **dbt unit tests** (the `unit_tests:` YAML, dbt 1.8+) on real logic, for example the weighted score calculation and the SCD versioning.
- Severity: use `warn` for known data issues found in the source, documented in the YAML, and `error` for everything else.

## Documentation

- A description for every model and every column, in `_models.yml` files per folder. Write them so a stakeholder **and** an AI agent reading the docs could query the model correctly: say the grain, the keys, the units and any caveats.
- Doc blocks (`{% docs %}`) for definitions reused across models (for example "active learner").
- `dbt docs generate` runs cleanly. Put a screenshot of the lineage graph in the README.

## Metrics (semantic layer)

Define a semantic model on `fct_enrolments` and `fct_assessment_submissions`, with metrics such as:
- completion rate (Pass or Distinction over all enrolments)
- withdrawal rate
- average assessment score
- on-time submission rate
- active learners (at least one click in the period)

Each metric gets a clear description written for AI and MCP consumption. Stretch: query them with `mf query` and paste one example into the README.

## Git workflow and CI

- `main` is protected. Every piece of work goes on a branch (`feat/staging-models`, `feat/dim-learner-scd2`, and so on) and is merged through a pull request with a short description and a self-review checklist: grain stated, tests added, docs added, AI output reviewed.
- Aim for at least 5 PRs, so the history shows a real workflow.
- GitHub Action (`.github/workflows/dbt-ci.yml`): on every pull request, set up Python, install requirements, run `dbt deps`, then `dbt build` against the sample data. The PR can't merge unless it passes.
- Optional: `sqlfluff` linting in the same workflow.

## README (the part employers read)

1. One paragraph: what the project is and the question it answers.
2. A lineage graph screenshot and a star schema diagram (Mermaid is fine).
3. Design decisions: why each grain, why SCD2 on the learner, how fan-out is prevented.
4. Tests summary: how many tests there are, what they cover, and any data issues they found (with real numbers).
5. **Findings:** 3 to 4 insights with real numbers, for example how withdrawal rates differ by engagement in the first 4 weeks.
6. How I used AI: built with Claude Code, with every model reviewed by hand. Link to `AI_DEVELOPMENT_LOG.md`.
7. How to run it: clone, install, download the data, `dbt build`.
8. Dataset credit (OULAD, CC-BY 4.0, Kuzilek, Hlosta and Zdrahal, 2017).

## AI_DEVELOPMENT_LOG.md template

| Date | Task | What Claude Code produced | What was wrong | How I caught it | Fix |
| --- | --- | --- | --- | --- | --- |
| | | | | (test failed / row count / read the SQL / checked source) | |

Aim for 3 to 5 real entries. They become the interview answer to "tell me about a time AI got something wrong".

## Two-day plan

**Day 1**
1. Set up the repo, virtual environment, dbt-duckdb, `profiles.yml` and `.gitignore`. Download the data and make the sample. (PR 1)
2. Sources and the 7 staging models, with tests and docs. (PR 2)
3. `dim_module_presentation`, `dim_assessment`, `dim_learning_material` and `dim_date`. (PR 3)
4. `fct_assessment_submissions` and `fct_daily_learning_activity`, with relationship and fan-out tests.

**Day 2**
5. `dim_learner` as SCD2, then `fct_enrolments`, with SCD and unit tests. (PR 4)
6. GitHub Actions CI on the sample data. (PR 5)
7. Metrics YAML, `dbt docs generate`, and the lineage screenshot.
8. Run the findings queries, then write the README and finish the AI log. (PR 6)
9. Check: delete your local DuckDB file, clone the repo fresh, follow the README, and confirm `dbt build` passes.

## Done when

- [ ] `dbt build` passes on the full data locally and on the sample in CI
- [ ] Every model and column is documented
- [ ] SCD2 learner dimension is tested
- [ ] At least 2 unit tests
- [ ] 5 or more merged PRs, with CI on each
- [ ] README findings use real numbers from queries
- [ ] AI log has real entries
- [ ] Sheldon can explain every model's grain and joins without notes
