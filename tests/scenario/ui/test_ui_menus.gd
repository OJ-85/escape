extends ScenarioTest
## The menus, used with nothing but real gamepad events.

var _gallery: UiGallery = null
var _screens: Array[StringName] = []


func before_each() -> void:
	_screens.clear()
	Events.ui.screen_opened.connect(_on_screen_opened)
	UiService.current()


func after_each() -> void:
	Events.ui.screen_opened.disconnect(_on_screen_opened)
	UiService.current().reset_bindings()
	UiService.current().use_keyboard()
	for def: ContentDef in Content.registry(&"settings").all():
		Settings.reset_to_default(def.id)
	Settings.save_file()
	if is_instance_valid(_gallery):
		_gallery.free()
	GameFlow.force(GameFlow.State.BOOT)
	super.after_each()


func _on_screen_opened(screen: StringName) -> void:
	_screens.append(screen)


func _open_gallery() -> void:
	_gallery = (load(SandboxIndex.find("ui/gallery")) as PackedScene).instantiate() as UiGallery
	add_child(_gallery)
	await wait_process_frames(2)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await wait_process_frames(2)


func _button(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		await _send(event)


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		await _send(event)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _focused_text() -> String:
	return (_focused() as Button).text


## Moves down until a control passes the check. Fails if the list ends first.
func _go_down_to(is_it: Callable) -> bool:
	for _step: int in 60:
		if _focused() != null and is_it.call(_focused()) as bool:
			return true
		await _button(JOY_BUTTON_DPAD_DOWN)
	return false


func _go_to(text: String) -> void:
	var found: bool = await _go_down_to(
		func(control: Control) -> bool:
			return control is Button and (control as Button).text == text
	)
	assert_true(found, "can reach %s" % text)


func test_new_game_asks_before_replacing_a_run() -> void:
	await _open_gallery()
	assert_eq(_focused_text(), "ui.menu.continue")
	await _go_to("ui.menu.new_game")
	await _button(JOY_BUTTON_A)
	assert_eq(_screens[-1], &"new_game")
	await _button(JOY_BUTTON_A)
	assert_eq(_focused_text(), "ui.cancel", "the safe answer comes first")
	await _button(JOY_BUTTON_A)
	assert_eq(_gallery.flow.calls.size(), 0)
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_DPAD_UP)
	await _button(JOY_BUTTON_A)
	assert_eq(_gallery.flow.calls, [[&"new_game", &"slot_1"]] as Array[Array])
	assert_eq(_gallery.saves.saves_of(&"slot_1").size(), 3, "the flow deletes the old run later")


func test_load_and_delete_saves() -> void:
	await _open_gallery()
	await _go_to("ui.menu.load_game")
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_A)
	assert_eq(_screens[-1], &"saves")
	await _button(JOY_BUTTON_A)
	assert_eq(_gallery.flow.calls[-1], [&"load_save", &"a"])
	await _go_to("ui.saves.delete")
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_DPAD_UP)
	await _button(JOY_BUTTON_A)
	assert_eq(_gallery.saves.saves_of(&"slot_1").size(), 0)
	assert_not_null(_focused(), "the list of runs has the focus again")
	await _button(JOY_BUTTON_B)
	assert_eq(_focused_text(), "ui.menu.load_game", "back where it was opened")


func test_every_settings_page_works_by_gamepad() -> void:
	await _open_gallery()
	await _go_to("ui.menu.settings")
	await _button(JOY_BUTTON_A)
	var settings: UiSettingsScreen = _gallery.menu.screen.top() as UiSettingsScreen
	var pages: int = settings.tabs.page_count()
	assert_gt(pages, 3)
	for page: int in pages:
		assert_eq(settings.tabs.current, page)
		assert_true(settings.is_ancestor_of(_focused()), "page %d has the focus" % page)
		# Reaching the last control from the first means nothing between them is a dead end.
		var last: String = "ui.settings.reset"
		if settings.tabs.current == settings._shown_categories().find(&"controls"):
			last = "ui.controls.reset"
		await _go_to(last)
		await _button(JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(settings.tabs.current, 0, "goes around")
	await _button(JOY_BUTTON_B)
	assert_eq(_focused_text(), "ui.menu.settings")


func test_changing_settings_by_gamepad() -> void:
	await _open_gallery()
	var settings: UiSettingsScreen = UiSettingsScreen.new()
	_gallery.menu.screen.push(settings)
	settings.open_category(&"audio")
	await wait_process_frames(2)
	assert_true(_focused() is HSlider)
	await _button(JOY_BUTTON_DPAD_LEFT)
	assert_almost_eq((_focused() as HSlider).value, 0.95, 0.001)
	settings.open_category(&"accessibility")
	await _go_to("ui.settings.subtitle_size.medium")
	await _button(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(Settings.value(&"setting.accessibility.subtitle_size"), "large")
	await _button(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_focused_text(), "ui.settings.subtitle_size.large", "stops at the end")
	await _go_to("ui.settings.reset")
	await _button(JOY_BUTTON_A)
	assert_eq(Settings.value(&"setting.accessibility.subtitle_size"), "medium")
	Settings.set_value(&"setting.interface.scale", 1.2)
	assert_almost_eq(_gallery.menu.root.scale.x, 1.2, 0.001)
	await _button(JOY_BUTTON_B)
	Settings.load_file()
	assert_almost_eq(Settings.number(&"setting.interface.scale"), 1.2, 0.001, "stored on leaving")


func test_remapping_by_gamepad_persists() -> void:
	await _open_gallery()
	var settings: UiSettingsScreen = UiSettingsScreen.new()
	_gallery.menu.screen.push(settings)
	settings.open_category(&"controls")
	await wait_process_frames(2)
	var is_dodge: Callable = func(control: Control) -> bool:
		return control is UiRebindButton and (control as UiRebindButton).action == &"dodge"
	assert_true(await _go_down_to(is_dodge))
	await _button(JOY_BUTTON_DPAD_RIGHT)
	var button: UiRebindButton = _focused() as UiRebindButton
	assert_eq(button.device, UiBindings.Device.GAMEPAD)

	# "Back" is an input like any other while a button is waited for.
	await _button(JOY_BUTTON_A)
	assert_true(button.capturing)
	await _button(JOY_BUTTON_Y)
	assert_false(button.capturing)
	assert_eq(
		UiBindings.encode(UiBindings.event_for(&"dodge", UiBindings.Device.GAMEPAD)), "button:3"
	)
	assert_true(settings.is_active(), "still on the page")

	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_START)
	assert_false(button.capturing, "start cancels")
	await _button(JOY_BUTTON_A)
	await _key(KEY_K)
	assert_false(button.capturing, "so does the other device")
	assert_eq(
		UiBindings.encode(UiBindings.event_for(&"dodge", UiBindings.Device.GAMEPAD)), "button:3"
	)

	# What a restart does.
	UiBindings.reset()
	UiBindings.load_file()
	var pressed: InputEventJoypadButton = InputEventJoypadButton.new()
	pressed.button_index = JOY_BUTTON_Y
	pressed.pressed = true
	assert_true(pressed.is_action_pressed(&"dodge"))


func test_pause_menu_stops_and_resumes_the_game() -> void:
	await open_sandbox("ui/ui")
	await _button(JOY_BUTTON_START)
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	assert_eq(_focused_text(), "ui.pause.resume")
	await _go_to("ui.menu.settings")
	await _button(JOY_BUTTON_A)
	assert_eq(_screens[-1], &"settings")
	await _button(JOY_BUTTON_B)
	assert_eq(_focused_text(), "ui.menu.settings")
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)

	var from: Vector2 = sandbox.player.global_position
	await _button(JOY_BUTTON_B)
	await seconds(0.3)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	assert_almost_eq(sandbox.player.global_position, from, Vector2.ONE, "the press did not dodge")
	await _button(JOY_BUTTON_START)
	await _button(JOY_BUTTON_START)
	await seconds(0.1)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING, "start also closes it")
