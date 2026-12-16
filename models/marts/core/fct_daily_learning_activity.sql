-- Grain: one row per learner per module presentation per learning material per
-- day. Key: learner_id + module_presentation_key + learning_material_key +
-- activity_date.
--
-- The source has 2,195,960 rows that repeat this grain (787,170 exact
-- duplicates, 1,408,790 with a different click count). Decision: sum every
-- row, so the fact keeps every published click. source_row_count shows how
-- many source rows each fact row combines. Its distribution has a bump at 6
-- and a sharp drop at 7 (see the model description).
--
-- learner_key (to the SCD2 dim_learner) is added in step 5; until then the
-- fact carries learner_id.

with activity as (

    select * from {{ ref('stg_oulad__student_vle') }}

),

calendar as (

    select * from {{ ref('int_presentation_calendar') }}

),

-- Collapse repeated rows to the grain BEFORE joining anything.
daily as (

    select
        learner_id,
        module_code,
        presentation_code,
        learning_material_id,
        activity_day,
        sum(clicks) as clicks,
        count(*) as source_row_count
    from activity
    group by learner_id, module_code, presentation_code, learning_material_id, activity_day

),

final as (

    select
        -- Same inputs as the dimensions hash, so the keys match without a join.
        -- relationships tests prove it.
        {{ dbt_utils.generate_surrogate_key(['daily.module_code', 'daily.presentation_code']) }}
            as module_presentation_key,
        {{ dbt_utils.generate_surrogate_key(['daily.learning_material_id']) }}
            as learning_material_key,
        daily.learner_id,
        calendar.presentation_start_date + daily.activity_day as activity_date,
        daily.activity_day,
        daily.clicks,
        daily.source_row_count

    from daily
    -- Many daily rows to one calendar row (calendar is unique per
    -- presentation), so this join cannot add rows. The grain test would fail
    -- if it did.
    inner join calendar
        on  daily.module_code = calendar.module_code
        and daily.presentation_code = calendar.presentation_code

)

select * from final
