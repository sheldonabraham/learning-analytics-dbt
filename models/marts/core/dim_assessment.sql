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

        -- 11 exams have no date in the source. The OULAD documentation says a
        -- missing final exam date means the exam is at the end of the last
        -- presentation week, so use the presentation length. is_due_day_imputed
        -- marks these rows.
        coalesce(assessments.due_day, calendar.presentation_length_days) as due_day,
        assessments.due_day is null as is_due_day_imputed,

        calendar.presentation_start_date
            + coalesce(assessments.due_day, calendar.presentation_length_days) as due_date

    from assessments
    -- Many assessments to one presentation, and calendar is unique per
    -- presentation, so this join cannot add rows. Tested by equal_rowcount
    -- against stg_oulad__assessments.
    inner join calendar
        on  assessments.module_code = calendar.module_code
        and assessments.presentation_code = calendar.presentation_code

)

select * from final
