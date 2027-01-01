extends GutTest


func after_each() -> void:
	Settings.reset_to_default(UiMotion.REDUCE)
	Settings.reset_to_default(UiContrast.SETTING)
	Settings.reset_to_default(UiService.GLYPHS)


func test_materials_share_layout_with_the_flat_theme() -> void:
	UiService.current()
	var project := ThemeDB.get_project_theme()
	assert_gt(UiSkin._worked.size(), 12)
	for path: String in UiSkin._worked:
		var textured := UiSkin._worked[path]
		assert_eq(textured.get_minimum_size(), UiSkin._original[path].get_minimum_size(), path)
	var button := project.get_stylebox(&"normal", &"Button")
	assert_true(button is StyleBoxTexture)
	Settings.set_value(UiContrast.SETTING, true)
	assert_true(project.get_stylebox(&"normal", &"Button") is StyleBoxFlat)
	Settings.set_value(UiContrast.SETTING, false)
	assert_eq(button, project.get_stylebox(&"normal", &"Button"))


func test_deck_buttons_follow_the_binding_and_share_the_xbox_face_layout() -> void:
	UiService.current()
	var glyph := UiGlyph.create(&"ui_tab_next", UiBindings.Device.GAMEPAD)
	add_child_autofree(glyph)
	Settings.set_value(UiService.GLYPHS, "deck")
	assert_eq(glyph._family, UiGlyph.DECK)
	assert_eq(glyph._shoulder_label(), "R1")
	assert_eq(UiGlyph.FACE_LETTERS[UiGlyph.DECK], UiGlyph.FACE_LETTERS[UiService.XBOX])
	Settings.set_value(UiService.GLYPHS, "xbox")
	assert_eq(glyph._shoulder_label(), "RB")


func test_the_last_value_wins_even_while_the_number_is_moving() -> void:
	var number := UiKit.plain_label("100%")
	add_child_autofree(number)
	UiMotion.count(number, .9)
	UiMotion.count(number, 1.3)
	await wait_process_frames(11)
	assert_eq(number.text, "130%")
	UiMotion.count(number, 1.)
	Settings.set_value(UiMotion.REDUCE, true)
	UiMotion.count(number, 1.4)
	assert_eq(number.text, "140%")
	await wait_process_frames(10)
	assert_eq(number.text, "140%")


func test_reduced_motion_removes_the_knock_and_fade() -> void:
	Settings.set_value(UiMotion.REDUCE, true)
	var screen := UiConfirm.create(&"ui.saves.replace", &"ui.saves.replace_text")
	add_child_autofree(screen)
	assert_eq(screen.content.modulate.a, 1.)
	await wait_process_frames(2)
	assert_eq(screen.content.position, Vector2.ZERO)
	screen.close()
	assert_true(screen.is_queued_for_deletion())
