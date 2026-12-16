-- Known source issue (severity warn): submissions dated after the learner
-- unregistered from the presentation. Banked results are excluded, because
-- their submitted_day is a placeholder (-1). Returns one row per such
-- submission.

{{ config(severity = 'warn') }}

select
    submissions.learner_id,
    submissions.assessment_key,
    submissions.submitted_day,
    registrations.unregistered_day
from {{ ref('fct_assessment_submissions') }} as submissions
inner join {{ ref('dim_module_presentation') }} as presentations
    on submissions.module_presentation_key = presentations.module_presentation_key
inner join {{ ref('stg_oulad__student_registration') }} as registrations
    on  submissions.learner_id = registrations.learner_id
    and presentations.module_code = registrations.module_code
    and presentations.presentation_code = registrations.presentation_code
where not submissions.is_banked
  and submissions.submitted_day > registrations.unregistered_day
