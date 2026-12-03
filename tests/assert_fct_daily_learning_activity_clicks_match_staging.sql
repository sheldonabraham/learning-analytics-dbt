-- Fails (returns a row) if summing to the fact grain lost or added anything:
-- total clicks must equal stg_oulad__student_vle, and source_row_count must
-- add up to the staging row count (every source row counted exactly once).

with fact as (

    select
        sum(clicks) as total_clicks,
        sum(source_row_count) as total_source_rows
    from {{ ref('fct_daily_learning_activity') }}

),

staging as (

    select
        sum(clicks) as total_clicks,
        count(*) as total_source_rows
    from {{ ref('stg_oulad__student_vle') }}

)

select
    fact.total_clicks as fact_clicks,
    staging.total_clicks as staging_clicks,
    fact.total_source_rows as fact_source_rows,
    staging.total_source_rows as staging_rows
from fact
cross join staging
where fact.total_clicks <> staging.total_clicks
   or fact.total_source_rows <> staging.total_source_rows
