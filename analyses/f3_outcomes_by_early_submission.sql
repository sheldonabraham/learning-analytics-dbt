-- F3. Does submitting an assessment in the first 4 weeks matter?
-- Outcomes for learners who submitted at least one assessment by day 27
-- against those who submitted none. Only enrolments still registered on
-- day 28, and only the 16 module presentations with a non-exam assessment
-- due by day 27 (in EEE and GGG the first is due on day 33 or 61, so
-- "none by day 27" would be expected there).

with presentations_with_early_assessment as (

    select distinct module_code, presentation_code
    from {{ ref('dim_assessment') }}
    where not is_exam and due_day <= 27

),

enrolments as (

    select
        e.assessments_submitted_by_day_27 > 0 as submitted_by_day_27,
        e.final_result

    from {{ ref('fct_enrolments') }} as e
    inner join {{ ref('dim_module_presentation') }} as mp
        on e.module_presentation_key = mp.module_presentation_key
    inner join presentations_with_early_assessment as p
        on mp.module_code = p.module_code
        and mp.presentation_code = p.presentation_code
    where e.is_registered_on_day_28

)

select
    case when submitted_by_day_27 then 'At least one' else 'None' end as submitted_by_day_27,
    count(*) as enrolments,
    round(100.0 * avg((final_result in ('Pass', 'Distinction'))::int), 1) as completion_rate_pct,
    round(100.0 * avg((final_result = 'Fail')::int), 1) as fail_pct,
    round(100.0 * avg((final_result = 'Withdrawn')::int), 1) as withdrawn_pct

from enrolments
group by submitted_by_day_27
order by submitted_by_day_27 desc
