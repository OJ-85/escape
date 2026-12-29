extends ScenarioTest
## A conversation played with buttons only.

var stage: DialogueStage = null
var screen: DialogueScreen:
	get:
		return stage.screen


func before_each() -> void:
	await open_sandbox("dialogue")
	stage = DialogueStage.current(get_tree())


## Sends a real event, because menus listen to events and not to action states.
func _tap(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_physics_frames(3)


func _text() -> String:
	return screen.runner.line["text_key"] as String


func test_a_conversation_with_a_gamepad() -> void:
	var story: StoryEvents = StoryEvents.bus()
	watch_signals(story)
	assert_true(stage.is_open())
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	assert_eq(_text(), "dialogue.samples.mae.look")
	await _tap(JOY_BUTTON_A)
	assert_true(screen.is_revealed(), "the first press shows the whole line")
	assert_eq(_text(), "dialogue.samples.mae.look")
	while screen.runner.choices.is_empty():
		await _tap(JOY_BUTTON_A)
	assert_eq(_text(), "dialogue.samples.mae.hub")
	# The offered job comes first, then the question, then goodbye.
	assert_eq(screen.runner.choices.size(), 3)
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_DPAD_UP)
	await _tap(JOY_BUTTON_A)
	if _text() == "dialogue.samples.mae.hub":
		await _tap(JOY_BUTTON_A)
	assert_eq(_text(), "dialogue.samples.mae.line_1")
	while screen.runner.choices.is_empty():
		await _tap(JOY_BUTTON_A)
	assert_eq(screen.runner.choices.size(), 2, "it can be asked only once")
	await _tap(JOY_BUTTON_B)
	if stage.is_open():
		await _tap(JOY_BUTTON_B)
	assert_false(stage.is_open(), "back is the same as saying goodbye")
	await wait_physics_frames(3)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	assert_signal_emitted_with_parameters(story, "npc_talked", [&"npc.samples.mae"])


func test_a_second_conversation_waits_its_turn() -> void:
	stage.open(&"dialogue.samples.abel")
	assert_eq(screen.runner.def.id, &"dialogue.samples.mae")
	while screen.runner.choices.is_empty():
		await _tap(JOY_BUTTON_A)
	screen.runner.choose(screen.runner.leaving_choice())
	screen.show_now()
	await wait_physics_frames(6)
	assert_true(stage.is_open())
	assert_eq(screen.runner.def.id, &"dialogue.samples.abel")
