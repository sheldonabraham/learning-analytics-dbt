-- D1. Data issues found while building the models.
-- One row per issue, with the number the README quotes.

select 'VLE fact rows built from more than one source row' as issue,
       count(*) filter (where source_row_count > 1) as value
from {{ ref('fct_daily_learning_activity') }}

union all

select 'VLE source rows combined into those fact rows',
       sum(source_row_count) filter (where source_row_count > 1)
from {{ ref('fct_daily_learning_activity') }}

union all

select 'Exams with an imputed due day (end of presentation)',
       count(*) filter (where is_due_day_imputed)
from {{ ref('dim_assessment') }}

union all

select 'Submissions to exams with an imputed due day',
       count(*) filter (where is_due_day_imputed and not is_banked)
from {{ ref('fct_assessment_submissions') }}

union all

select 'Banked submissions (no lateness)',
       count(*) filter (where is_banked)
from {{ ref('fct_assessment_submissions') }}

union all

select 'Learners with more than one SCD2 version',
       count(*) from (
           select learner_id from {{ ref('dim_learner') }}
           group by learner_id having count(*) > 1
       )
