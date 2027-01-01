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
	assert_eq(_screens[-1], &"run_setup")
	assert_eq(_gallery.flow.calls.size(), 0, "how to play comes before the start")
	await _go_to("ui.setup.start")
	await _button(JOY_BUTTON_A)
	assert_eq(_screens[-1], &"opening")
	# The first line is there at once.
	for _line: int in Content.tuning(&"opening").integer("lines") - 1:
		await _button(JOY_BUTTON_A)
		assert_eq(_gallery.flow.calls.size(), 0, "every line is read first")
	await _button(JOY_BUTTON_A)
	assert_eq(_gallery.flow.calls, [[&"new_game", &"slot_1"]] as Array[Array])
	assert_eq(_gallery.saves.saves_of(&"slot_1").size(), 3, "the flow deletes the old run later")


func test_one_life_is_asked_for_and_never_remembered() -> void:
	var mode: RunMode = RunMode.current()
	mode.next_id = &"one_life"
	await _open_gallery()
	_gallery.menu.screen.push(UiRunSetupScreen.create(&"slot_2"))
	await wait_process_frames(2)
	assert_eq(mode.next_id, RunMode.STANDARD, "every new game begins with the usual choice")
	assert_eq(_focused_text(), "progression.mode.standard", "the difficulty comes first")
	mode.next_id = &"one_life"
	await _go_to("ui.setup.start")
	await _button(JOY_BUTTON_A)
	assert_eq(_focused_text(), "ui.cancel")
	await _button(JOY_BUTTON_B)
	assert_eq(_screens.count(&"opening"), 0)
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_DPAD_UP)
	await _button(JOY_BUTTON_A)
	assert_eq(_screens[-1], &"opening")
	await _button(JOY_BUTTON_B)
	assert_eq(_gallery.flow.calls, [[&"new_game", &"slot_2"]] as Array[Array], "back skips")
	mode.next_id = RunMode.STANDARD


func test_leaving_warns_only_when_the_run_could_not_be_saved() -> void:
	await _open_gallery()
	_gallery.menu.screen.push(UiPauseScreen.new())
	await wait_process_frames(2)
	_gallery.flow.can_save = false
	await _go_to("ui.pause.menu")
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_DPAD_UP)
	await _button(JOY_BUTTON_A)
	assert_eq(_gallery.flow.calls.size(), 0, "nothing is lost without being told")
	assert_eq(_focused_text(), "ui.cancel")
	await _button(JOY_BUTTON_B)
	_gallery.flow.can_save = true
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_DPAD_UP)
	await _button(JOY_BUTTON_A)
	assert_eq(_gallery.flow.calls, [[&"open_menu"]] as Array[Array])


func test_settings_stand_in_their_own_order_and_explain_themselves() -> void:
	await _open_gallery()
	var defs: Array[SettingDef] = UiSettingsScreen.defs_of(&"audio")
	assert_eq(defs[0].id, &"setting.audio.master", "the volume of everything comes first")
	var settings: UiSettingsScreen = UiSettingsScreen.new()
	_gallery.menu.screen.push(settings)
	settings.open_category(&"accessibility")
	await wait_process_frames(2)
	var texts: Array[String] = []
	for node: Node in settings.find_children("*", "Label", true, false):
		if (node as Label).is_visible_in_tree():
			texts.append((node as Label).text)
	assert_has(texts, Localization.text(&"ui.settings.high_contrast.about"))


func test_high_contrast_changes_the_theme_and_back() -> void:
	await _open_gallery()
	var theme: Theme = ThemeDB.get_project_theme()
	var muted: Color = theme.get_color(&"font_color", &"CaptionLabel")
	var panel: StyleBox = theme.get_stylebox(&"panel", &"HudPanel")
	Settings.set_value(UiContrast.SETTING, true)
	assert_gt(theme.get_color(&"font_color", &"CaptionLabel").v, muted.v + 0.2)
	assert_eq((theme.get_stylebox(&"panel", &"HudPanel") as StyleBoxFlat).bg_color.a, 1.0)
	Settings.reset_to_default(UiContrast.SETTING)
	assert_eq(theme.get_color(&"font_color", &"CaptionLabel"), muted)
	assert_eq(theme.get_stylebox(&"panel", &"HudPanel"), panel)


func test_the_game_pauses_when_the_window_is_left() -> void:
	await open_sandbox("ui/ui")
	Settings.set_value(UiPauseMenu.PAUSE_ON_LEAVING, false)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_process_frames(2)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)
	Settings.reset_to_default(UiPauseMenu.PAUSE_ON_LEAVING)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_process_frames(2)
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	assert_eq(_focused_text(), "ui.pause.resume")


func test_a_finger_is_not_a_mouse_and_taps_the_words() -> void:
	UiService.is_touch = true
	UiService.current().use_gamepad(0)
	await _open_gallery()
	_gallery.menu.screen.push(UiSlotsScreen.create(true))
	await wait_process_frames(2)
	var back: UiPrompt = null
	for node: Node in _gallery.menu.screen.top().find_children("*", "UiPrompt", true, false):
		if (node as UiPrompt).glyph.action == &"ui_cancel":
			back = node as UiPrompt
		else:
			assert_false((node as UiPrompt).visible, "a finger chooses by touching")
	assert_false(back.glyph.visible, "no button of that name is on the screen")
	assert_false(FlowBrowserBack.is_needed(get_tree()), "this screen shows its way back")
	var at: Vector2 = back.get_global_transform_with_canvas() * (back.size / 2.0)
	for down: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = click.position
		click.pressed = down
		get_viewport().push_input(click, true)
		await wait_process_frames(2)
	assert_eq(_focused_text(), "ui.menu.continue", "back in the main menu")
	assert_true(UiService.current().is_gamepad(), "a tap does not bring back the keyboard")
	UiService.is_touch = false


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


func test_close_during_open_returns_focus_before_the_picture_has_gone() -> void:
	await _open_gallery()
	var home := _gallery.menu.screen
	var previous := _focused_text()
	var question := UiConfirm.create(&"ui.saves.replace", &"ui.saves.replace_text")
	home.push(question)
	await wait_process_frames(2)
	assert_eq(_focused_text(), "ui.close")
	question.close()
	# The main menu rebuilds its buttons when it resumes.
	assert_true(home.content.is_ancestor_of(_focused()))
	assert_eq(_focused_text(), previous)
	assert_false(question.is_active())
	assert_eq(home.top(), home)
	await wait_process_frames(11)
	assert_false(is_instance_valid(question))
	assert_eq(home.content.modulate.a, 1.)


func test_intro_and_calibration_fit_the_handheld_at_large_scale() -> void:
	for page: UiScreen in [OpeningScreen.new(), UiBrightnessScreen.new()]:
		var host := Control.new()
		# Same 1080-unit canvas as the golden harness at 1280 by 800.
		host.size = Vector2(1728, 1080) / 1.4
		add_child_autofree(host)
		host.add_child(page)
		await wait_process_frames(6)
		for node: Node in page.content.find_children("*", "Control", true, false):
			if node is Label or node is Button:
				var box := (node as Control).get_global_rect()
				assert_lte(box.end.x, host.size.x + 1., str(node.name))
				assert_lte(box.end.y, host.size.y + 1., str(node.name))
		host.hide()
