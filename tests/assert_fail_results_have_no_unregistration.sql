-- Known source issue (severity warn): an enrolment that ended in Fail should
-- not have an unregistration day. 9 do on the full data. final_result is
-- treated as the truth.

{{ config(severity = 'warn') }}

select learner_id, module_presentation_key, final_result, unregistered_day
from {{ ref('fct_enrolments') }}
where final_result = 'Fail'
  and unregistered_day is not null
