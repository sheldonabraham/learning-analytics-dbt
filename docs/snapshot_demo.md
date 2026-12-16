# SCD type 2 two ways: dim_learner and a dbt snapshot

`dim_learner` and `snp_learner_profile` both keep a history of learner attributes as SCD type 2 rows. They get that history in different ways.

| | `dim_learner` | `snp_learner_profile` (dbt snapshot) |
| --- | --- | --- |
| Source | `studentInfo`, which already records attributes once per enrolment | `seeds/learner_profile.csv`, a small file edited by hand |
| How versions are made | rebuilt from history on every `dbt build`: a new version where a tracked attribute differs from the learner's previous enrolment | captured as changes happen: each `dbt snapshot` run compares the data with the saved rows and records any change |
| `valid_from` means | a business date: the start of the presentation where the value was first recorded | a run time: when `dbt snapshot` first saw the value |
| Past changes | recovered from the data | lost if they happened before the first run or between two runs |
| Rebuild from scratch | gives the same result | gives one version per row; history lives only in the warehouse table |
| Fits | historical data that already carries time | live systems that overwrite their records |

## Demo

Run on 16 December 2026 against a separate DuckDB file, so the dev warehouse was not changed. Output copied from the query below.

**Run 1:** `dbt seed --select learner_profile` then `dbt snapshot`.

| learner_id | age_band | studied_credits | dbt_valid_from | dbt_valid_to |
| ---: | --- | ---: | --- | --- |
| 11391 | 55<= | 240 | 2026-12-16 22:59:30.775631 | 9999-12-31 00:00:00 |
| 165733 | 0-35 | 30 | 2026-12-16 22:59:30.775631 | 9999-12-31 00:00:00 |
| 685015 | 35-55 | 150 | 2026-12-16 22:59:30.775631 | 9999-12-31 00:00:00 |

**Edit by hand:** in `seeds/learner_profile.csv`, learner 685015's `studied_credits` from 150 to 180.

**Run 2:** `dbt seed --select learner_profile` then `dbt snapshot` again.

| learner_id | age_band | studied_credits | dbt_valid_from | dbt_valid_to |
| ---: | --- | ---: | --- | --- |
| 11391 | 55<= | 240 | 2026-12-16 22:59:30.775631 | 9999-12-31 00:00:00 |
| 165733 | 0-35 | 30 | 2026-12-16 22:59:30.775631 | 9999-12-31 00:00:00 |
| 685015 | 35-55 | 150 | 2026-12-16 22:59:30.775631 | **2026-12-16 22:59:42.354326** |
| 685015 | 35-55 | **180** | **2026-12-16 22:59:42.354326** | 9999-12-31 00:00:00 |

The snapshot closed the old row for learner 685015 and added a new one, 12 seconds later: the time between the two runs, not when the learner's credits really changed. The other two learners were unchanged, so they kept one row each. The snapshot tests (one current row per learner, unique `dbt_scd_id`) passed on this two-version state.

The committed seed is back in its original state, so a fresh build has one version per learner.

## Try it

```powershell
dbt seed --select learner_profile
dbt snapshot
# edit a value in seeds/learner_profile.csv, then:
dbt seed --select learner_profile
dbt snapshot
```

Query the result:

```sql
select learner_id, age_band, studied_credits, dbt_valid_from, dbt_valid_to
from snp_learner_profile
order by learner_id, dbt_valid_from;
```
