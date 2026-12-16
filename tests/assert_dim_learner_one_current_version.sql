-- Fails (returns rows) for any learner without exactly one current version.

select
    learner_id,
    count(*) filter (where is_current) as current_versions
from {{ ref('dim_learner') }}
group by learner_id
having count(*) filter (where is_current) <> 1
