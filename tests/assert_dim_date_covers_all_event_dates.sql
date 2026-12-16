-- Fails (returns rows) if any event date in the data has no row in dim_date.
-- Events: registration, unregistration, assessment due, submission and VLE
-- activity, each converted to a date as presentation start plus day offset.

with calendar as (

    select * from {{ ref('int_presentation_calendar') }}

),

event_offsets as (

    select module_code, presentation_code, registered_day as day_offset, 'registration' as event_type
    from {{ ref('stg_oulad__student_registration') }}

    union all
    select module_code, presentation_code, unregistered_day, 'unregistration'
    from {{ ref('stg_oulad__student_registration') }}

    union all
    select module_code, presentation_code, due_day, 'assessment due'
    from {{ ref('stg_oulad__assessments') }}

    union all
    select assessments.module_code, assessments.presentation_code, submissions.submitted_day, 'submission'
    from {{ ref('stg_oulad__student_assessment') }} as submissions
    inner join {{ ref('stg_oulad__assessments') }} as assessments
        on submissions.assessment_id = assessments.assessment_id

    union all
    select distinct module_code, presentation_code, activity_day, 'vle activity'
    from {{ ref('stg_oulad__student_vle') }}

),

event_dates as (

    select distinct
        event_offsets.event_type,
        calendar.presentation_start_date + event_offsets.day_offset as event_date
    from event_offsets
    inner join calendar
        on  event_offsets.module_code = calendar.module_code
        and event_offsets.presentation_code = calendar.presentation_code
    where event_offsets.day_offset is not null

)

select event_dates.*
from event_dates
left join {{ ref('dim_date') }} as dim_date
    on event_dates.event_date = dim_date.date_day
where dim_date.date_day is null
