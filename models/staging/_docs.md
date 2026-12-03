{% docs module_code %}
Three-letter code of the Open University module (AAA to GGG). Not unique on its
own: a module runs several times, once per presentation.
{% enddocs %}

{% docs presentation_code %}
Code of one run (presentation) of a module: the year plus a letter for the
start month, B for February and J for October. For example 2013J started in
October 2013. Use it together with module_code to identify a module
presentation.
{% enddocs %}

{% docs learner_id %}
Identifier of a learner (id_student in the source). One learner can be enrolled
on several module presentations, so it is not unique in enrolment-level models.
{% enddocs %}

{% docs assessment_id %}
Identifier of an assessment (id_assessment in the source). Unique across all
module presentations.
{% enddocs %}

{% docs learning_material_id %}
Identifier of a learning material in the virtual learning environment (VLE)
(id_site in the source). Unique across all module presentations.
{% enddocs %}

{% docs day_offset %}
Whole number of days relative to the start of the module presentation, as given
in the source. 0 is the start day, negative values are before the start. It is
not a calendar date: int_presentation_calendar converts offsets to dates.
{% enddocs %}
