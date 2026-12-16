-- Grain: one row per learner per version of their attributes (SCD type 2).
-- Surrogate key: learner_key. Natural key: learner_id + valid_from.
--
-- The versioning logic lives in int_learner_versions, so that
-- int_enrolment_learner_version can use it without an intermediate model
-- depending on a mart. Facts get learner_key from int_enrolment_learner_version.

select
    learner_key,
    learner_id,
    version_number,
    valid_from,
    valid_to,
    is_current,
    gender,
    region,
    highest_education,
    imd_band,
    age_band,
    studied_credits,
    has_disability
from {{ ref('int_learner_versions') }}
