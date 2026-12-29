extends GutTest
## Look-ahead, zoom and shake.

const SHAKE_SETTING: StringName = &"setting.accessibility.screen_shake"

var _tuning: TuningTable = Content.tuning(&"player")
var _camera: PlayerCamera = null


func before_each() -> void:
	_camera = PlayerCamera.new()
	add_child_autofree(_camera)
	# The tests step the camera themselves.
	_camera.set_process(false)


func after_each() -> void:
	Settings.reset_to_default(SHAKE_SETTING)


func _run(seconds: float) -> void:
	for _frame: int in roundi(seconds * 60.0):
		_camera._process(1.0 / 60.0)


func test_shows_the_planned_width() -> void:
	assert_almost_eq(1920.0 / _camera.zoom.x, Units.m(_tuning.number("camera.view_width_m")), 0.01)


func test_looks_ahead_towards_the_aim_and_comes_back() -> void:
	_camera.aim_reach = Vector2.DOWN
	_run(0.05)
	assert_gt(_camera.offset.y, 0.0)
	assert_lt(_camera.offset.y, Units.m(_tuning.number("camera.aim_ahead_m")), "moves smoothly")
	_run(3.0)
	assert_almost_eq(_camera.offset.y, Units.m(_tuning.number("camera.aim_ahead_m")), 0.1)
	_camera.aim_reach = Vector2.ZERO
	_run(3.0)
	assert_almost_eq(_camera.offset.y, 0.0, 0.1)


func test_zoom_factors_multiply_and_go_away() -> void:
	var normal: float = _camera.target_zoom()
	_camera.set_zoom_factor(&"a", 0.5)
	_camera.set_zoom_factor(&"b", 0.8)
	assert_almost_eq(_camera.target_zoom(), normal * 0.4, 0.001)
	_run(3.0)
	assert_almost_eq(_camera.zoom.x, normal * 0.4, 0.001)
	_camera.clear_zoom_factor(&"a")
	_camera.clear_zoom_factor(&"b")
	_run(3.0)
	assert_almost_eq(_camera.zoom.x, normal, 0.001)


func test_shakes_on_request_and_settles() -> void:
	Events.fx.shake_requested.emit(0.4, 0.5)
	Events.fx.shake_requested.emit(1.0, 0.5)
	assert_almost_eq(_camera.shake_strength(), 1.0, 0.001, "the strongest counts")
	var moved: float = 0.0
	for _frame: int in 15:
		_run(1.0 / 60.0)
		moved = maxf(moved, _camera.offset.length())
	assert_gt(moved, 0.5)
	assert_almost_eq(_camera.shake_strength(), 0.5, 0.05)
	_run(0.5)
	assert_eq(_camera.shake_strength(), 0.0)
	assert_eq(_camera.offset, Vector2.ZERO)


func test_the_setting_turns_shaking_off() -> void:
	Settings.set_value(SHAKE_SETTING, 0.0)
	_camera.shake(1.0, 1.0)
	_run(0.2)
	assert_eq(_camera.offset, Vector2.ZERO)


func test_a_kick_pushes_the_view_and_swings_back() -> void:
	Events.fx.kick_requested.emit(Vector2.LEFT, 1.0)
	Events.fx.kick_requested.emit(Vector2.RIGHT, 0.2)
	_run(1.0 / 60.0)
	assert_lt(_camera.offset.x, -1.0, "the strongest counts")
	_run(1.0)
	assert_eq(_camera.offset, Vector2.ZERO)
