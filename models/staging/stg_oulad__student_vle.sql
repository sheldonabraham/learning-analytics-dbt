-- Grain: one row per source row. There is no natural key: on the full data,
-- 787,170 rows are exact duplicates of another row. All rows are kept here,
-- and fct_daily_learning_activity sums clicks to one row per learner per
-- material per day.

with source as (

    select * from {{ source('oulad', 'student_vle') }}

),

renamed as (

    select
        cast(id_student as integer) as learner_id,
        code_module as module_code,
        code_presentation as presentation_code,
        cast(id_site as integer) as learning_material_id,

        -- Days relative to the presentation start (negative = before it).
        cast(date as integer) as activity_day,

        cast(sum_click as integer) as clicks

    from source

)

select * from renamed
