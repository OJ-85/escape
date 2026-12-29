extends GutTest
## What is remembered over all runs, and the credits.

const PATH: String = "user://test_ending_record.cfg"

var _record: EndingRecord = null


func before_each() -> void:
	DirAccess.remove_absolute(PATH)
	_record = EndingRecord.new()
	_record.path = PATH
	add_child_autofree(_record)


func after_each() -> void:
	DirAccess.remove_absolute(PATH)


func _outcome(id: StringName, day: int) -> EscapeOutcome:
	var outcome: EscapeOutcome = EscapeOutcome.new()
	outcome.ending_id = id
	outcome.day = day
	outcome.resolve()
	return outcome


func test_it_counts_and_keeps_the_earliest_day() -> void:
	assert_false(_record.has_any())
	assert_eq(_record.note(_outcome(&"under", 31)), [&"under"] as Array[StringName])
	assert_eq(_record.note(_outcome(&"under", 24)), [] as Array[StringName])
	_record.note(_outcome(&"under", 38))
	_record.load_file()
	assert_eq(_record.times(&"under"), 3)
	assert_eq(_record.best_day(&"under"), 24)
	assert_true(_record.has_escaped())
	assert_eq(_record.pages_of(&"under").front().text_key, &"ending.under.dust")


func test_only_real_endings_count_and_only_escapes_unlock() -> void:
	for id: StringName in [&"act1", &"samples.culvert", &"first_playable"]:
		_record.note(_outcome(id, 3))
	assert_false(_record.has_any())
	for id: StringName in [&"ash", &"stay"]:
		assert_eq(_record.note(_outcome(id, 40)).size(), 0)
	assert_true(_record.has_any())
	assert_false(_record.has_escaped())


func test_a_damaged_record_starts_over() -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string('[under]\ntimes="many"\nbest_day=-4\npages=7\n')
	file.close()
	_record.load_file()
	assert_eq(_record.times(&"under"), 0)
	assert_eq(_record.best_day(&"under"), 0)
	assert_eq(_record.pages_of(&"under").size(), 0)


func test_every_escape_has_a_memento_that_exists() -> void:
	for def: EndingDef in EndingDef.ways_out():
		var item: StringName = EndingRecord.memento_of(def.short_id())
		assert_eq(item != &"", def.escaped, String(def.id))
		if item != &"":
			assert_true(Content.items.has(item), String(item))


func test_the_credits_name_their_texts_and_licences() -> void:
	var data: Dictionary = CreditsData.read()
	var keys: Array = [data["closing_key"]]
	for section: Dictionary in data["sections"]:
		keys.append(section["title_key"])
		keys.append(section.get("note_key", section["title_key"]))
		assert_gt((section["names"] as Array).size(), 0)
	for key: String in keys:
		assert_true(Localization.has_key(StringName(key)), key)
	var licences: Array[Dictionary] = CreditsData.licences()
	assert_gt(licences.size(), 20, "the engine brings many of them")
	for licence: Dictionary in licences:
		assert_gt((licence["text"] as String).length(), 60, licence["name"] as String)
