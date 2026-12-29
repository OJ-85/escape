extends SavesFixture
## The copy of the newest save that the page of the browser version keeps.

const AUTO: StringName = &"slot_1.auto"


func test_a_newer_copy_is_taken_back() -> void:
	GameClock.set_time(2, 10.0)
	saves.save_game(AUTO)
	var early: String = saves.export_text(AUTO)
	GameClock.set_time(3, 10.0)
	OS.delay_msec(5)
	saves.save_game(AUTO)
	var late: String = saves.export_text(AUTO)
	assert_false(FlowBrowserSaves.take_back(saves, AUTO, early), "the file is newer")
	assert_eq(saves.info(AUTO).day, 3)
	assert_false(FlowBrowserSaves.take_back(saves, AUTO, late), "they are the same")
	assert_true(saves.import_text(AUTO, early))
	assert_eq(saves.info(AUTO).day, 2)
	assert_true(FlowBrowserSaves.take_back(saves, AUTO, late), "the page is newer")
	assert_eq(saves.info(AUTO).day, 3)
	saves.delete_slot(AUTO)
	assert_true(FlowBrowserSaves.take_back(saves, AUTO, late), "the file never arrived")
	assert_true(saves.load_game(AUTO))


func test_rubbish_is_not_taken_back() -> void:
	saves.save_game(AUTO)
	var text: String = saves.export_text(AUTO)
	assert_false(FlowBrowserSaves.take_back(saves, &"slot_2", "rubbish"))
	assert_false(FlowBrowserSaves.take_back(saves, &"slot_2", text.left(text.length() - 9)))
	assert_false(FlowBrowserSaves.take_back(saves, &"elsewhere", text))
	assert_eq(saves.slots().size(), 1)


func test_a_file_goes_into_a_free_run() -> void:
	saves.save_game(AUTO)
	var text: String = saves.export_text(AUTO)
	assert_eq(FlowBrowserSaves.add_file(saves, "rubbish"), &"flow.load.import_damaged")
	assert_eq(FlowBrowserSaves.add_file(saves, text), &"flow.load.imported")
	assert_true(saves.has_slot(&"slot_2"))
	assert_eq(FlowBrowserSaves.add_file(saves, text), &"flow.load.imported")
	assert_eq(FlowBrowserSaves.add_file(saves, text), &"flow.load.import_full")


func test_a_new_run_leaves_nothing_of_the_old_one() -> void:
	GameClock.set_time(9, 10.0)
	for id: StringName in [&"slot_1", AUTO, AUTO, &"slot_2"]:
		saves.save_game(id)
	GameClock.set_time(1, 10.0)
	saves.save_game(AUTO)
	saves.delete_run(&"slot_1", AUTO)
	assert_eq(saves.saves_of(&"slot_1").size(), 1)
	assert_eq(saves.info(AUTO).day, 1)
	assert_false(FileAccess.file_exists(FOLDER.path_join("slot_1.auto.save.bak")))
	assert_true(saves.has_slot(&"slot_2"))
