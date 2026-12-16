-- Grain: one row per assessment.
-- Surrogate key: assessment_key. Natural key: assessment_id.

with assessments as (

    select * from {{ ref('stg_oulad__assessments') }}

),

calendar as (

    select * from {{ ref('int_presentation_calendar') }}

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['assessments.assessment_id']) }} as assessment_key,
        assessments.assessment_id,
        assessments.module_code,
        assessments.presentation_code,
        assessments.assessment_type,

        -- An exam is the final assessment of a presentation. Module CCC has two
        -- exams per presentation, so this is not "the" final exam.
        assessments.assessment_type = 'Exam' as is_exam,

        assessments.weight_pct,
        assessments.due_day,

        -- Null where due_day is null (11 exams): the date is not invented.
        calendar.presentation_start_date + assessments.due_day as due_date

    from assessments
    -- Many assessments to one presentation, and calendar is unique per
    -- presentation, so this join cannot add rows. Tested by equal_rowcount
    -- against stg_oulad__assessments.
    inner join calendar
        on  assessments.module_code = calendar.module_code
        and assessments.presentation_code = calendar.presentation_code

)

select * from final
