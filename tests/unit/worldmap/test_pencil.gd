extends GutTest


func after_each() -> void:
	Settings.reset_to_default(UiMotion.REDUCE)


func test_notes_can_be_read_and_erased_before_the_pencil_stops() -> void:
	var view := WorldMapView.new()
	autofree(view)
	autofree(view._marks)
	var record := WorldMapRecord.new(Vector2i(128, 128))
	record.written.connect(view._write_note)
	Settings.set_value(UiMotion.REDUCE, false)
	assert_true(record.add_note(Vector2.ONE, &"safe", "home"))
	assert_eq(view._stroke, 0.)
	assert_eq(record.notes[0]["text"], "home")
	record.remove_note(0)
	assert_true(record.notes.is_empty())
	Settings.set_value(UiMotion.REDUCE, true)
	record.add_note(Vector2.ONE, &"locked", "")
	assert_eq(view._stroke, 1.)
