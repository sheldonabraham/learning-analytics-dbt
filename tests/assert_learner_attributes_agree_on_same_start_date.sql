-- Known source issue (severity warn): a learner's enrolments that start on the
-- same day should record the same learner attributes. One learner (685015)
-- has age_band 0-35 on one module and 35-55 on another; int_learner_versions
-- keeps the older band. Returns one row per learner and date that disagree.

{{ config(severity = 'warn') }}

select
    info.learner_id,
    calendar.presentation_start_date,
    count(*) as enrolments
from {{ ref('stg_oulad__student_info') }} as info
inner join {{ ref('int_presentation_calendar') }} as calendar
    on  info.module_code = calendar.module_code
    and info.presentation_code = calendar.presentation_code
group by info.learner_id, calendar.presentation_start_date
having count(*) > 1
   and (   count(distinct gender) > 1
        or count(distinct region) > 1
        or count(distinct highest_education) > 1
        or count(distinct coalesce(imd_band, '<null>')) > 1
        or count(distinct age_band) > 1
        or count(distinct studied_credits) > 1
        or count(distinct has_disability) > 1)
