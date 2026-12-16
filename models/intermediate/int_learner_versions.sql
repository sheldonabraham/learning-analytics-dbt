-- Grain: one row per learner per version of their attributes (SCD type 2,
-- rebuilt from history).
-- Key: learner_key (hash of learner_id + valid_from).
--
-- studentInfo records a learner's attributes once per enrolment. This model
-- orders each learner's enrolments by presentation start date and starts a
-- new version only when a tracked attribute differs from the previous point
-- in time. valid_from is the start date of the presentation where the new
-- value was first recorded, not the real date it changed.
--
-- previous_attempts is NOT tracked: it counts earlier attempts at one module,
-- so it belongs to the enrolment (fct_enrolments), not the learner.

with enrolments as (

    select
        info.learner_id,
        calendar.presentation_start_date,
        info.gender,
        info.region,
        info.highest_education,
        info.imd_band,
        info.age_band,
        info.studied_credits,
        info.has_disability
    from {{ ref('stg_oulad__student_info') }} as info
    inner join {{ ref('int_presentation_calendar') }} as calendar
        on  info.module_code = calendar.module_code
        and info.presentation_code = calendar.presentation_code

),

-- One row per learner per start date. Enrolments on two modules that start
-- the same day are one point in time. Their attributes agree in the source,
-- with one exception (learner 685015, age_band; tested with severity warn):
-- max() then takes the older age band, since age only goes up. max() on the
-- other columns just makes the choice deterministic.
points_in_time as (

    select
        learner_id,
        presentation_start_date as recorded_date,
        max(gender) as gender,
        max(region) as region,
        max(highest_education) as highest_education,
        max(imd_band) as imd_band,
        max(age_band) as age_band,
        max(studied_credits) as studied_credits,
        max(has_disability) as has_disability
    from enrolments
    group by learner_id, presentation_start_date

),

-- A point starts a new version if it is the learner's first, or if any
-- tracked attribute differs from the previous point. "is distinct from"
-- treats null = null as no change (imd_band can be null).
flagged as (

    select
        *,
        case
            when lag(recorded_date) over learner_timeline is null then true
            when gender            is distinct from lag(gender)            over learner_timeline then true
            when region            is distinct from lag(region)            over learner_timeline then true
            when highest_education is distinct from lag(highest_education) over learner_timeline then true
            when imd_band          is distinct from lag(imd_band)          over learner_timeline then true
            when age_band          is distinct from lag(age_band)          over learner_timeline then true
            when studied_credits   is distinct from lag(studied_credits)   over learner_timeline then true
            when has_disability    is distinct from lag(has_disability)    over learner_timeline then true
            else false
        end as is_new_version
    from points_in_time
    window learner_timeline as (partition by learner_id order by recorded_date)

),

-- Keep only the points that start a version. Attributes do not change within
-- a version, so the first point describes the whole version.
versions as (

    select
        learner_id,
        recorded_date as valid_from,

        -- The next version's valid_from, not included in this version.
        -- The current version runs to 9999-12-31, so joins need no null case.
        coalesce(
            lead(recorded_date) over learner_versions,
            cast('9999-12-31' as date)
        ) as valid_to,

        lead(recorded_date) over learner_versions is null as is_current,
        row_number() over learner_versions as version_number,

        gender,
        region,
        highest_education,
        imd_band,
        age_band,
        studied_credits,
        has_disability

    from flagged
    where is_new_version
    window learner_versions as (partition by learner_id order by recorded_date)

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['learner_id', 'valid_from']) }} as learner_key,
        *
    from versions

)

select * from final
