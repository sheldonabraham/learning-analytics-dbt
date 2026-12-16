-- Known source issue (severity warn): an enrolment that ended in Withdrawn
-- should have an unregistration day. 93 do not on the full data. They count
-- as withdrawn (final_result is the truth) and as registered on day 28.

{{ config(severity = 'warn') }}

select learner_id, module_presentation_key, final_result, unregistered_day
from {{ ref('fct_enrolments') }}
where final_result = 'Withdrawn'
  and unregistered_day is null
