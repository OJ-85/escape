extends ScenarioTest
## The field guide fills in while somebody plays, and a gamepad reads it.


func after_each() -> void:
	UiService.current().use_keyboard()
	super.after_each()


func _button(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_process_frames(2)


func _focused_text() -> String:
	return (get_viewport().gui_get_focus_owner() as Button).text


func test_seeing_a_husk_opens_its_entry() -> void:
	var yard: GuideSandbox = await open_sandbox("guide") as GuideSandbox
	var husk: GuideEntryDef = GuideEntryDef.about(&"enemy.husk")
	assert_false(yard.book.knows(husk))
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	system.spawn(&"enemy.husk", Vector2(Units.m(5.0), 0), Layers.Level.STREET, &"", true)
	yard.player.global_rotation = 0.0
	await seconds(1.5)
	assert_true(yard.book.knows(husk))
	assert_has(yard.book.items(), &"item.cloth", "what is carried is known")


func test_one_that_lies_in_wait_is_not_given_away() -> void:
	var yard: GuideSandbox = await open_sandbox("guide") as GuideSandbox
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	system.spawn(&"enemy.crawler", Vector2(Units.m(8.0), 0), Layers.Level.STREET, &"", true)
	await seconds(1.5)
	assert_false(yard.book.knows(GuideEntryDef.about(&"enemy.crawler")))


func test_a_gamepad_reads_every_chapter() -> void:
	var yard: GuideSandbox = await open_sandbox("guide") as GuideSandbox
	yard.book.meet(&"enemy.husk")
	var page: GuidePage = yard.open_guide()
	await wait_process_frames(3)
	assert_eq(_focused_text(), "Husk   New", "what is new comes first")
	await _button(JOY_BUTTON_DPAD_DOWN)
	assert_false(yard.book.is_unread(&"guide.husk"))
	assert_eq(get_viewport().gui_get_focus_owner(), page.heading_of(&"people"))
	await _button(JOY_BUTTON_A)
	assert_eq(get_viewport().gui_get_focus_owner(), page.heading_of(&"people"), "empty, but open")
	for _step: int in 6:
		await _button(JOY_BUTTON_DPAD_DOWN)
	assert_eq(get_viewport().gui_get_focus_owner(), page.heading_of(&"papers"))
	await _button(JOY_BUTTON_B)
	await wait_process_frames(3)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
