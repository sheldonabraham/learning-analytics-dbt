-- Fails (returns a row) unless the fact has exactly 8,459,320 rows: the number
-- of distinct (learner, presentation, material, day) combinations in the full
-- studentVle. Runs on the full data only; skipped on the sample in CI, where
-- the count is different.

{{ config(enabled = var('oulad_data_path') == 'data/raw') }}

select count(*) as row_count
from {{ ref('fct_daily_learning_activity') }}
having count(*) <> 8459320
