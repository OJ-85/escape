extends GutTest
## Game speed, swapped sticks, keys for aiming, and which target aim assistance picks.

const AHEAD: Array[Vector2] = [Vector2(100, 10), Vector2(60, 40), Vector2(-20, 0)]

var _flow: GameFlow.State = GameFlow.State.BOOT


func before_each() -> void:
	_flow = GameFlow.state


func after_each() -> void:
	GameFlow.force(_flow)
	for id: StringName in [AccessSpeed.SETTING, UiService.SWAP_STICKS]:
		Settings.reset_to_default(id)
	AccessSpeed.moment = 1.0
	UiBindings.reset()


func test_only_play_is_slowed_down() -> void:
	GameFlow.force(GameFlow.State.PLAYING)
	Settings.set_value(AccessSpeed.SETTING, "50")
	assert_almost_eq(Engine.time_scale, 0.5, 0.001)
	GameFlow.change_to(GameFlow.State.PAUSED)
	assert_eq(Engine.time_scale, 1.0, "menus keep their speed")
	GameFlow.change_to(GameFlow.State.PLAYING)
	assert_almost_eq(Engine.time_scale, 0.5, 0.001)


func test_a_blow_does_not_undo_the_chosen_speed() -> void:
	GameFlow.force(GameFlow.State.PLAYING)
	Settings.set_value(AccessSpeed.SETTING, "80")
	AccessSpeed.moment = 0.1
	assert_almost_eq(Engine.time_scale, 0.08, 0.001)
	Settings.set_value(AccessSpeed.SETTING, "60")
	AccessSpeed.moment = 1.0
	assert_almost_eq(Engine.time_scale, 0.6, 0.001, "changed in the middle of it")


func test_a_damaged_setting_never_stops_the_game() -> void:
	Settings.set_value(AccessSpeed.SETTING, "nonsense")
	assert_gt(AccessSpeed.share(), 0.0)


func test_the_sticks_trade_places_and_come_back() -> void:
	var right: InputEventJoypadMotion = InputEventJoypadMotion.new()
	right.axis = JOY_AXIS_RIGHT_X
	right.axis_value = 1.0
	assert_true(right.is_action_pressed(&"aim_right"))
	Settings.set_value(UiService.SWAP_STICKS, true)
	assert_true(right.is_action_pressed(&"move_right"))
	assert_false(right.is_action_pressed(&"aim_right"))
	Settings.set_value(UiService.SWAP_STICKS, false)
	assert_true(right.is_action_pressed(&"aim_right"))


func test_aiming_can_have_keys() -> void:
	assert_false(UiBindings.is_fixed(&"aim_left", UiBindings.Device.KEYBOARD))
	UiBindings.bind(&"aim_left", UiBindings.decode("key:%d" % KEY_LEFT))
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_LEFT
	press.pressed = true
	assert_true(press.is_action_pressed(&"aim_left"))


func test_the_target_closest_to_the_aim_is_picked() -> void:
	assert_eq(AccessAim.in_cone(AHEAD, Vector2.RIGHT, 0.7, 200.0), Vector2(100, 10))
	assert_eq(AccessAim.in_cone(AHEAD, Vector2.RIGHT, 0.7, 80.0), Vector2(60, 40), "in reach")
	assert_eq(AccessAim.in_cone(AHEAD, Vector2.UP, 0.2, 200.0), Vector2.ZERO)


func test_without_an_aim_the_nearest_counts() -> void:
	assert_eq(AccessAim.nearest(AHEAD, 200.0), Vector2(-20, 0))
	assert_eq(AccessAim.nearest(AHEAD, 10.0), Vector2.ZERO)
