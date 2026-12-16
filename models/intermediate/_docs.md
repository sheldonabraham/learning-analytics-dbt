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
