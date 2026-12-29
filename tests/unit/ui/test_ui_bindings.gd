extends GutTest
## Changing, swapping and storing key bindings.

const FILE: String = "user://test_controls.cfg"
const KEYBOARD: UiBindings.Device = UiBindings.Device.KEYBOARD
const GAMEPAD: UiBindings.Device = UiBindings.Device.GAMEPAD


func after_each() -> void:
	UiBindings.reset()
	DirAccess.remove_absolute(FILE)


func _bound(action: StringName, device: UiBindings.Device) -> String:
	return UiBindings.encode(UiBindings.event_for(action, device))


func test_every_listed_action_exists_and_has_a_name() -> void:
	for action: StringName in UiBindings.actions():
		assert_true(InputMap.has_action(action), action)
		assert_true(Localization.has_key(StringName("ui.action." + action)), action)


func test_a_new_binding_replaces_only_its_own_device() -> void:
	assert_eq(UiBindings.bind(&"torch", UiBindings.decode("key:%d" % KEY_L)), &"")
	assert_eq(_bound(&"torch", KEYBOARD), "key:%d" % KEY_L)
	assert_eq(_bound(&"torch", GAMEPAD), "button:%d" % JOY_BUTTON_DPAD_UP)
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_F
	press.pressed = true
	assert_false(press.is_action_pressed(&"torch"), "the old key is free")
	press.physical_keycode = KEY_L
	assert_true(press.is_action_pressed(&"torch"))


func test_a_taken_input_is_swapped() -> void:
	var dodge: InputEvent = UiBindings.event_for(&"dodge", GAMEPAD)
	assert_eq(UiBindings.bind(&"traverse", dodge), &"dodge")
	assert_eq(_bound(&"traverse", GAMEPAD), "button:%d" % JOY_BUTTON_B)
	assert_eq(_bound(&"dodge", GAMEPAD), "button:%d" % JOY_BUTTON_A)


func test_an_action_without_an_input_takes_one_away() -> void:
	assert_null(UiBindings.event_for(&"map", GAMEPAD))
	assert_eq(UiBindings.bind(&"map", UiBindings.event_for(&"torch", GAMEPAD)), &"torch")
	assert_null(UiBindings.event_for(&"torch", GAMEPAD))


func test_reload_shares_the_gamepad_button_of_interact() -> void:
	assert_eq(_bound(&"reload", KEYBOARD), "key:%d" % KEY_R)
	assert_eq(_bound(&"reload", GAMEPAD), "button:%d" % JOY_BUTTON_X)
	assert_true(UiBindings.is_fixed(&"reload", GAMEPAD))
	assert_eq(UiBindings.bind(&"dodge", UiBindings.decode("button:%d" % JOY_BUTTON_X)), &"interact")
	assert_eq(_bound(&"interact", GAMEPAD), "button:%d" % JOY_BUTTON_B)
	assert_eq(_bound(&"reload", GAMEPAD), "button:%d" % JOY_BUTTON_B)
	UiBindings.save_file(FILE)
	UiBindings.reset()
	UiBindings.load_file(FILE)
	assert_eq(_bound(&"reload", GAMEPAD), "button:%d" % JOY_BUTTON_B, "after a restart too")


func test_changes_survive_a_restart() -> void:
	UiBindings.bind(&"attack_light", UiBindings.decode("mouse:%d" % MOUSE_BUTTON_XBUTTON1))
	UiBindings.bind(&"shove", UiBindings.decode("axis:%d" % JOY_AXIS_TRIGGER_LEFT))
	UiBindings.bind(&"map", UiBindings.event_for(&"torch", GAMEPAD))
	assert_eq(UiBindings.save_file(FILE), OK)
	UiBindings.reset()
	assert_eq(_bound(&"attack_light", KEYBOARD), "mouse:%d" % MOUSE_BUTTON_LEFT)
	UiBindings.load_file(FILE)
	assert_eq(_bound(&"attack_light", KEYBOARD), "mouse:%d" % MOUSE_BUTTON_XBUTTON1)
	assert_eq(_bound(&"shove", GAMEPAD), "axis:%d:1" % JOY_AXIS_TRIGGER_LEFT)
	assert_eq(_bound(&"block", GAMEPAD), "button:%d" % JOY_BUTTON_LEFT_SHOULDER, "swapped")
	assert_null(UiBindings.event_for(&"torch", GAMEPAD), "stays without an input")
	assert_eq(_bound(&"dodge", KEYBOARD), "key:%d" % KEY_ALT, "unchanged ones keep the default")


func test_a_damaged_file_leaves_the_defaults() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("keyboard", "torch", "nonsense")
	file.set_value("keyboard", "dodge", 12)
	file.set_value("gamepad", "sprint", "key:65")
	file.set_value("gamepad", "move_up", "button:3")
	file.save(FILE)
	UiBindings.load_file(FILE)
	assert_eq(_bound(&"torch", KEYBOARD), "key:%d" % KEY_F)
	assert_eq(_bound(&"dodge", KEYBOARD), "key:%d" % KEY_ALT)
	assert_eq(_bound(&"sprint", GAMEPAD), "button:%d" % JOY_BUTTON_LEFT_STICK)
	assert_eq(_bound(&"move_up", GAMEPAD), "axis:%d:-1" % JOY_AXIS_LEFT_Y)


func test_only_real_presses_become_bindings() -> void:
	var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	assert_null(UiBindings.from_input(stick), "sticks stay where they are")
	stick.axis = JOY_AXIS_TRIGGER_RIGHT
	assert_not_null(UiBindings.from_input(stick))
	stick.axis_value = 0.2
	assert_null(UiBindings.from_input(stick), "a trigger must be pulled")
	assert_null(UiBindings.from_input(InputEventKey.new()))
	assert_true(UiBindings.is_reserved(UiBindings.decode("key:%d" % KEY_ESCAPE)))
	assert_true(UiBindings.is_fixed(&"move_up", GAMEPAD))
	assert_false(UiBindings.is_fixed(&"move_up", KEYBOARD))
	assert_false(UiBindings.is_fixed(&"block", GAMEPAD), "triggers can change")


func test_gamepads_are_recognised_by_name() -> void:
	assert_eq(UiService.family_of("Sony DualSense"), UiService.PLAYSTATION)
	assert_eq(UiService.family_of("PS4 Controller"), UiService.PLAYSTATION)
	assert_eq(UiService.family_of("Nintendo Switch Pro Controller"), UiService.NINTENDO)
	assert_eq(UiService.family_of("Steam Virtual Gamepad"), UiService.XBOX)
	assert_eq(UiService.family_of(""), UiService.XBOX)


func test_every_setting_can_be_shown() -> void:
	for def: ContentDef in Content.registry(&"settings").all():
		var setting: SettingDef = def as SettingDef
		assert_true(
			Localization.has_key(StringName("ui.category." + setting.category)), setting.category
		)
		for key: StringName in UiSettingRow.option_keys(setting, setting.options):
			assert_true(Localization.has_key(key), key)
