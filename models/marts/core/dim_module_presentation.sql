-- Grain: one row per module presentation.
-- Surrogate key: module_presentation_key. Natural key: module_code + presentation_code.

with calendar as (

    select * from {{ ref('int_presentation_calendar') }}

),

-- Aggregated to one row per presentation BEFORE the join below, so joining it
-- cannot multiply presentation rows. Tested by equal_rowcount against
-- stg_oulad__courses.
assessment_counts as (

    select
        module_code,
        presentation_code,
        count(*) as assessment_count,
        count(*) filter (where assessment_type = 'Exam') as exam_count
    from {{ ref('stg_oulad__assessments') }}
    group by module_code, presentation_code

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['calendar.module_code', 'calendar.presentation_code']) }}
            as module_presentation_key,
        calendar.module_code,
        calendar.presentation_code,
        calendar.presentation_year,
        calendar.presentation_start_month,
        calendar.presentation_start_date,
        calendar.presentation_end_date,
        calendar.presentation_length_days,
        coalesce(assessment_counts.assessment_count, 0) as assessment_count,
        coalesce(assessment_counts.exam_count, 0) as exam_count

    from calendar
    left join assessment_counts
        on  calendar.module_code = assessment_counts.module_code
        and calendar.presentation_code = assessment_counts.presentation_code

)

select * from final
