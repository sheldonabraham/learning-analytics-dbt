{% docs presentation_start_date %}
Calendar date the module presentation started, assumed to be the 1st of the
start month (February for code B, October for code J). The source gives only
the month, not the day, so dates built from it can be out by up to a few weeks
in absolute terms, but the gaps between them (days, weeks) are exact.
{% enddocs %}

{% docs surrogate_key %}
Surrogate key: an MD5 hash of the natural key, built with
dbt_utils.generate_surrogate_key. Facts join to dimensions on this column. It
has no meaning of its own; use the natural key columns to read or filter.
{% enddocs %}

{% docs scd_valid_from %}
First date this version of the learner's attributes applies: the start date
of the presentation where these values were first recorded. Included in the
version. Because the source records attributes only at enrolment, this is when
a change was first seen, not when it really happened.
{% enddocs %}

{% docs scd_valid_to %}
First date this version no longer applies: the next version's valid_from, not
included in this version. 9999-12-31 for the current version, so a date d
falls in a version when valid_from <= d and d < valid_to, with no null case.
{% enddocs %}

{% docs learner_key_fk %}
Foreign key to dim_learner: the version of the learner's attributes valid on
the start date of this enrolment's presentation (from
int_enrolment_learner_version). Use the presentation start date, not the
event date, to pick a version, because attributes are recorded per enrolment.
{% enddocs %}
