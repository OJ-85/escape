extends ScenarioTest


func test_first_line_and_all_six_answers_fit_the_handheld() -> void:
	await open_sandbox("dialogue")
	var screen := DialogueStage.current(get_tree()).screen
	var runner := screen.runner
	screen.size = Vector2(1234, 771)
	screen._text.add_theme_font_size_override(&"font_size", 40)
	runner.def = DialogueDef.find(&"dialogue.act1.wren_first")
	runner.line = runner.def.nodes[0]["lines"][0]
	screen.show_now()
	await wait_physics_frames(6)
	assert_true(screen.content.get_global_rect().encloses(screen._panel.get_global_rect()))
	runner.def = DialogueDef.find(&"dialogue.act1.wren")
	var hub := runner.def.node(&"hub")
	runner.line = hub["lines"][0]
	runner.choices.assign(hub["choices"])
	screen.show_now()
	await wait_physics_frames(6)
	assert_true(screen.content.get_global_rect().encloses(screen._panel.get_global_rect()))
	assert_eq(screen._face._key, "radio")
	assert_true(screen._player.visible)
	assert_eq(screen._answers.get_child_count(), 6)
	assert_true(screen._answers.is_ancestor_of(screen.get_viewport().gui_get_focus_owner()))
	runner.line = {"text_key": "dialogue.continue", "narration": true}
	runner.choices.clear()
	screen.show_now()
	assert_false(screen._face.visible)
	assert_false(screen._player.visible)
