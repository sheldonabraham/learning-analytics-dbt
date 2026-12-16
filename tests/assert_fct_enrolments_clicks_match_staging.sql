-- Fails (returns a row) if total clicks across all enrolments differ from
-- stg_oulad__student_vle: no activity lost or double counted on the way
-- through int_learner_weekly_engagement.

with fact as (
    select sum(total_clicks) as total_clicks from {{ ref('fct_enrolments') }}
),

staging as (
    select sum(clicks) as total_clicks from {{ ref('stg_oulad__student_vle') }}
)

select fact.total_clicks as fact_clicks, staging.total_clicks as staging_clicks
from fact
cross join staging
where fact.total_clicks <> staging.total_clicks
