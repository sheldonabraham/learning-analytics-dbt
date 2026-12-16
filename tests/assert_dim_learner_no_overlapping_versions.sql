-- Fails (returns rows) if two versions of the same learner overlap in time.
-- Periods are [valid_from, valid_to): two overlap when each starts before the
-- other ends. An overlap would make the range join in
-- int_enrolment_learner_version return two versions for one enrolment.

select
    earlier.learner_id,
    earlier.learner_key as earlier_key,
    later.learner_key as later_key,
    earlier.valid_from as earlier_from,
    earlier.valid_to as earlier_to,
    later.valid_from as later_from,
    later.valid_to as later_to
from {{ ref('dim_learner') }} as earlier
inner join {{ ref('dim_learner') }} as later
    on  earlier.learner_id = later.learner_id
    and earlier.learner_key <> later.learner_key
    and earlier.valid_from <= later.valid_from
where earlier.valid_from < later.valid_to
  and later.valid_from < earlier.valid_to
