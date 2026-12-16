-- Grain: one row per learner per module presentation per presentation week
-- with at least one click.
-- Key: learner_id + module_code + presentation_code + presentation_week.
--
-- Week 0 is days 0 to 6 of the presentation; weeks before the start are
-- negative (days -7 to -1 are week -1). Built from staging, so the
-- intermediate layer does not depend on a mart. Weeks with no clicks have no
-- row: treat a missing week as 0 clicks.

with activity as (

    select * from {{ ref('stg_oulad__student_vle') }}

),

weekly as (

    select
        learner_id,
        module_code,
        presentation_code,
        cast(floor(activity_day / 7.0) as integer) as presentation_week,
        sum(clicks) as clicks,
        count(distinct activity_day) as active_days,
        count(distinct learning_material_id) as materials_used
    from activity
    group by
        learner_id,
        module_code,
        presentation_code,
        cast(floor(activity_day / 7.0) as integer)

)

select * from weekly
