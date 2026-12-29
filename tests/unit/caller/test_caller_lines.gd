extends GutTest
## What a Caller says, and what gives it away.


func test_each_has_one_sentence_that_exists() -> void:
	var lines: Dictionary[StringName, bool] = {}
	for index: int in 200:
		var line: StringName = CallerBehaviour.line_for(StringName("infected.%d" % index))
		assert_eq(line, CallerBehaviour.line_for(StringName("infected.%d" % index)))
		assert_ne(tr(line), String(line), "%s has a text" % line)
		lines[line] = true
	assert_eq(lines.size(), CallerBehaviour.LINES, "all of them are used")


func test_a_survivor_never_uses_the_words_of_a_caller() -> void:
	for spoken: int in range(1, CallerKnock.LINES + 1):
		var words: String = tr("caller.survivor_%d" % spoken)
		for line: int in range(1, CallerBehaviour.LINES + 1):
			assert_ne(words, tr("caller.line_%d" % line))


func test_there_is_time_to_check_before_it_leaves() -> void:
	var def: NightEventDef = (
		Content.registry(&"night_events").get_def(&"night_event.caller_knock") as NightEventDef
	)
	assert_gt(def.param("knocks"), 3.0, "a survivor has said everything once")
	assert_gt(def.param("knocks") * def.param("every_seconds"), 30.0)
	assert_between(def.param("caller_share"), 0.3, 0.7, "neither answer is safe to assume")
