extends GutTest
## What a map remembers: explored squares, visited places and notes.

const CELLS: Vector2i = Vector2i(50, 38)

var _record: WorldMapRecord = null


func before_each() -> void:
	_record = WorldMapRecord.new(CELLS)


func after_each() -> void:
	Content.tuning(&"worldmap").clear_overrides()


## As a save file does it: through JSON, which turns every number into a float.
func _saved_and_loaded(into: WorldMapRecord) -> WorldMapRecord:
	into.load_dict(JSON.parse_string(JSON.stringify(_record.to_dict())) as Dictionary)
	return into


func test_exploring_stays_near_and_inside_the_sheet() -> void:
	assert_false(_record.is_explored(Vector2(20, 20)))
	_record.explore(Vector2(20, 20), 8.0)
	assert_true(_record.is_explored(Vector2(20, 20)))
	assert_true(_record.is_explored(Vector2(25, 20)))
	assert_false(_record.is_explored(Vector2(34, 20)))
	_record.explore(Vector2(-3, -3), 12.0)
	assert_true(_record.is_explored(Vector2(1, 1)))
	assert_false(_record.is_explored(Vector2(-1, -1)))
	assert_false(_record.is_explored(Vector2(1000, 1)))


func test_it_only_reports_what_is_new() -> void:
	watch_signals(_record)
	_record.explore(Vector2(20, 20), 8.0)
	_record.explore(Vector2(20, 20), 8.0)
	_record.visit(&"location.a.b")
	_record.visit(&"location.a.b")
	assert_signal_emit_count(_record, "changed", 2)


func test_the_explored_share_counts_only_the_given_area() -> void:
	var half: Rect2 = Rect2(0, 0, 24, 36)
	assert_eq(_record.explored_share(half), 0.0)
	_record.explore_all()
	assert_eq(_record.explored_share(half), 1.0)


func test_notes_are_found_by_the_nearest() -> void:
	_record.add_note(Vector2(10, 10), &"danger", "")
	_record.add_note(Vector2(14, 10), &"loot", "")
	assert_eq(_record.note_near(Vector2(13, 10), 5.0), 1)
	assert_eq(_record.note_near(Vector2(11, 10), 5.0), 0)
	assert_eq(_record.note_near(Vector2(30, 10), 5.0), -1)
	_record.remove_note(0)
	assert_eq(_record.note_near(Vector2(11, 10), 5.0), 0)
	assert_eq(_record.notes[0]["stamp"], &"loot")


func test_a_full_map_takes_no_more_notes() -> void:
	Content.tuning(&"worldmap").override("notes.most", 2)
	assert_true(_record.add_note(Vector2.ZERO, &"safe", ""))
	assert_true(_record.add_note(Vector2.ONE, &"safe", ""))
	assert_false(_record.add_note(Vector2(2, 2), &"safe", ""))
	assert_eq(_record.notes.size(), 2)


func test_long_words_are_cut() -> void:
	_record.add_note(Vector2.ZERO, &"safe", "  " + "x".repeat(200))
	var most: int = Content.tuning(&"worldmap").integer("notes.most_letters")
	assert_eq(_record.notes[0]["text"], "x".repeat(most))


func test_it_survives_saving() -> void:
	_record.explore(Vector2(20, 20), 9.0)
	_record.visit(&"location.a.b")
	_record.add_note(Vector2(10.5, 11.25), &"locked", 'Käytä "avainta", ok?')
	var loaded: WorldMapRecord = _saved_and_loaded(WorldMapRecord.new(CELLS))
	assert_eq(loaded.picture().get_data(), _record.picture().get_data())
	assert_eq(loaded.notes, _record.notes)
	assert_eq(loaded.visited, _record.visited)


func test_a_region_that_has_grown_keeps_the_notes() -> void:
	_record.explore_all()
	_record.add_note(Vector2(10, 11), &"locked", "")
	var loaded: WorldMapRecord = _saved_and_loaded(WorldMapRecord.new(CELLS * 2))
	assert_false(loaded.is_explored(Vector2(5, 5)))
	assert_eq(loaded.notes.size(), 1)
