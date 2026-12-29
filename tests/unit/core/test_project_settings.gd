extends GutTest
## Guards the engine settings every other test relies on.


func test_engine_version_is_the_pinned_one() -> void:
	var info: Dictionary = Engine.get_version_info()
	assert_eq("%d.%d.%s" % [info["major"], info["minor"], info["status"]], "4.8.stable")


func test_untyped_declarations_are_errors() -> void:
	var level: int = ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration")
	assert_eq(level, 2)


func test_world_has_no_gravity() -> void:
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
	assert_eq(gravity, 0.0, "the game is seen from above")


func test_menus_can_be_used_with_a_gamepad() -> void:
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.pressed = true
	press.button_index = JOY_BUTTON_A
	assert_true(press.is_action_pressed(&"ui_accept"))
	press.button_index = JOY_BUTTON_B
	assert_true(press.is_action_pressed(&"ui_cancel"))
