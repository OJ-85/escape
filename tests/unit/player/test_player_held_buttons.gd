extends GutTest
## One press of sprint or crouch can stand for holding it.

var _held: PlayerHeldButtons = null


func before_each() -> void:
	_held = PlayerHeldButtons.new()
	add_child_autofree(_held)


func after_each() -> void:
	for action: StringName in PlayerHeldButtons.SETTINGS:
		Settings.reset_to_default(PlayerHeldButtons.SETTINGS[action])
		Input.action_release(action)
	Input.action_release(&"move_right")


## A whole press of the first key of an action, down and up.
func _tap(action: StringName) -> void:
	var event: InputEventKey = InputEventKey.new()
	for each: InputEvent in InputMap.action_get_events(action):
		if each is InputEventKey:
			event = each.duplicate() as InputEventKey
	for down: bool in [true, false]:
		event = event.duplicate() as InputEventKey
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_process_frames(1)


func test_usually_a_button_has_to_be_held() -> void:
	await _tap(&"crouch")
	assert_false(Input.is_action_pressed(&"crouch"))


func test_crouch_stays_until_the_next_press() -> void:
	Settings.set_value(PlayerHeldButtons.SETTINGS[&"crouch"], true)
	await _tap(&"crouch")
	assert_true(Input.is_action_pressed(&"crouch"))
	await _tap(&"crouch")
	assert_false(Input.is_action_pressed(&"crouch"))


func test_a_sprint_ends_when_the_player_stands_still() -> void:
	Settings.set_value(PlayerHeldButtons.SETTINGS[&"sprint"], true)
	Input.action_press(&"move_right")
	await _tap(&"sprint")
	await wait_physics_frames(3)
	assert_true(Input.is_action_pressed(&"sprint"))
	Input.action_release(&"move_right")
	await wait_physics_frames(3)
	assert_false(Input.is_action_pressed(&"sprint"))


func test_turning_the_setting_off_lets_go() -> void:
	Settings.set_value(PlayerHeldButtons.SETTINGS[&"crouch"], true)
	await _tap(&"crouch")
	Settings.set_value(PlayerHeldButtons.SETTINGS[&"crouch"], false)
	assert_false(Input.is_action_pressed(&"crouch"))
