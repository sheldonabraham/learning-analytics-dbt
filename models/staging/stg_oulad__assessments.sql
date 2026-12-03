-- Grain: one row per assessment.
-- Key: assessment_id.

with source as (

    select * from {{ source('oulad', 'assessments') }}

),

renamed as (

    select
        cast(id_assessment as integer) as assessment_id,
        code_module as module_code,
        code_presentation as presentation_code,
        assessment_type,

        -- Days after the presentation start. Null for 11 final exams that have
        -- no date in the source ('?').
        cast(nullif(date, '?') as integer) as due_day,

        -- Percentage weight of the assessment in its presentation.
        cast(weight as double) as weight_pct

    from source

)

select * from renamed
