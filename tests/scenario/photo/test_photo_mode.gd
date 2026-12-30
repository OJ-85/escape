extends ScenarioTest
## The photo mode, with a gamepad only.


func after_each() -> void:
	PhotoAlbum.folder = ""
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


func _axis(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_frames_and_gives_the_game_back() -> void:
	var yard: PhotoSandbox = await open_sandbox("photo") as PhotoSandbox
	await seconds(0.3)
	var before: Camera2D = yard.get_viewport().get_camera_2d()
	var photo: PhotoScreen = yard.open_photo()
	await _button(JOY_BUTTON_DPAD_DOWN)
	assert_ne(yard.get_viewport().get_camera_2d(), before)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait_process_frames(36)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	assert_gt(photo.view.zoom, 1.1)
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	await wait_process_frames(18)
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	assert_gt(photo.view.shift.x, 0.0)
	var figure: ArtRig = yard.player.get_node("Visual") as ArtRig
	photo.choose(&"photo.player", PhotoScreen.HIDDEN)
	assert_false(figure.visible)
	await _button(JOY_BUTTON_B)
	await wait_process_frames(3)
	assert_eq(yard.get_viewport().get_camera_2d(), before)
	assert_true(figure.visible)
	assert_eq(GameFlow.state, GameFlow.State.PAUSED, "back in the pause menu")
	await _button(JOY_BUTTON_B)
	await wait_process_frames(3)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)


func test_the_panel_can_be_put_away() -> void:
	var yard: PhotoSandbox = await open_sandbox("photo") as PhotoSandbox
	yard.open_photo()
	await _button(JOY_BUTTON_DPAD_DOWN)
	assert_not_null(get_viewport().gui_get_focus_owner())
	await _button(JOY_BUTTON_Y)
	assert_null(get_viewport().gui_get_focus_owner())
	await _button(JOY_BUTTON_Y)
	assert_not_null(get_viewport().gui_get_focus_owner())
