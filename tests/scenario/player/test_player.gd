extends ScenarioTest
## The player on the sandbox course: timing, stamina, input devices, dodging and saving.

const COURSE: String = "player/course"
const WAYPOINTS: Array[Vector2] = [
	Vector2(-480, 200), Vector2(0, -200), Vector2(480, 200), Vector2(800, 0)
]

var _tuning: TuningTable = Content.tuning(&"player")
var _player: PlayerController = null


func after_each() -> void:
	_tuning.clear_overrides()
	super.after_each()


func _open() -> void:
	await open_sandbox(COURSE)
	_player = sandbox.player as PlayerController


func _speed() -> float:
	return Units.to_metres(_player.get_real_velocity().length())


## What crouching leaves of a walk. The stealth feature slows and quietens it.
func _crouch(what: String) -> float:
	return Content.tuning(&"stealth").number("crouch.%s" % what)


func _stamina() -> float:
	return MeterComponent.of(_player, MeterComponent.STAMINA).value


## Seconds needed for the whole course, or -1 when the bot gets stuck.
func _run_course() -> float:
	var start: int = Engine.get_physics_frames()
	for waypoint: Vector2 in WAYPOINTS:
		if not await walk_to(waypoint, 16.0):
			return -1.0
	return float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second


## The time the course should take at a constant speed.
func _ideal_seconds(speed_mps: float) -> float:
	var length: float = 0.0
	var from: Vector2 = _player.global_position
	for waypoint: Vector2 in WAYPOINTS:
		length += from.distance_to(waypoint)
		from = waypoint
	return Units.to_metres(length) / speed_mps


func test_bot_jogs_the_course_in_time() -> void:
	await _open()
	var ideal: float = _ideal_seconds(_tuning.number("jog.speed_mps"))
	var taken: float = await _run_course()
	assert_between(taken, ideal * 0.95, ideal * 1.08)
	assert_eq(_stamina(), 100.0, "jogging is free")


func test_bot_sprints_the_course_in_time_and_pays_stamina() -> void:
	await _open()
	var ideal: float = _ideal_seconds(_tuning.number("sprint.speed_mps"))
	Input.action_press(&"sprint")
	var taken: float = await _run_course()
	assert_between(taken, ideal * 0.95, ideal * 1.08)
	var cost: float = taken * _tuning.number("sprint.stamina_per_second")
	assert_almost_eq(_stamina(), 100.0 - cost, 3.0)


func test_sprint_runs_out_and_recovers() -> void:
	_tuning.override("sprint.stamina_per_second", 100.0)
	await _open()
	Input.action_press(&"sprint")
	Input.action_press(&"move_down")
	await seconds(0.5)
	assert_almost_eq(_speed(), _tuning.number("sprint.speed_mps"), 0.01)
	await seconds(0.8)
	assert_almost_eq(_speed(), _tuning.number("jog.speed_mps"), 0.01, "out of breath")
	Input.action_release(&"move_down")
	await seconds(4.0)
	assert_false(_player.stamina.exhausted)


func test_running_into_a_wall_costs_nothing() -> void:
	await _open()
	_player.place(Vector2(-917, 0), Layers.Level.STREET)
	Input.action_press(&"sprint")
	await hold(&"move_left", 1.0)
	assert_eq(_stamina(), 100.0)


func test_noise_follows_the_gait() -> void:
	await _open()
	var heard: Dictionary[StringName, float] = {}
	var listen: Callable = func(noise: NoiseEvent) -> void: heard[noise.id] = noise.radius_m
	Events.senses.noise_emitted.connect(listen)
	Input.action_press(&"crouch")
	await hold(&"move_down", 1.0)
	assert_almost_eq(heard[&"noise.walk"], 3.0 * _crouch("noise"), 0.001)
	Input.action_release(&"crouch")
	await hold(&"move_down", 1.0)
	assert_almost_eq(heard[&"noise.walk"], 3.0 * _tuning.number("jog.noise_scale"), 0.001)
	assert_false(heard.has(&"noise.sprint"))
	Input.action_press(&"sprint")
	await hold(&"move_up", 1.0)
	assert_almost_eq(heard[&"noise.sprint"], 9.0, 0.001)
	assert_eq(NoiseEmitter.of(_player).radius_scale, 1.0)
	Events.senses.noise_emitted.disconnect(listen)


func test_keyboard_and_mouse() -> void:
	await _open()
	await _key(KEY_D, true)
	await seconds(0.5)
	assert_almost_eq(_speed(), _tuning.number("jog.speed_mps"), 0.01)
	assert_almost_eq(_player.rotation, 0.0, 0.01, "faces the way it goes")
	await _key(KEY_SHIFT, true)
	await seconds(0.5)
	assert_almost_eq(_speed(), _tuning.number("sprint.speed_mps"), 0.01)
	await _key(KEY_SHIFT, false)
	await _key(KEY_CTRL, true)
	await seconds(0.5)
	assert_almost_eq(_speed(), _tuning.number("walk.speed_mps") * _crouch("speed"), 0.01)
	await _key(KEY_CTRL, false)

	# The pointer is straight above the player, near the top of the screen.
	await _point_at(Vector2(0.5, 0.05))
	await seconds(0.5)
	assert_almost_eq(_player.rotation, -PI / 2.0, 0.35, "aims at the pointer while moving")
	await _key(KEY_D, false)
	await seconds(1.0)
	assert_lt(_player.camera.offset.y, -30.0, "the camera looks towards the aim")
	var pointer: Vector2 = _player.get_viewport().get_visible_rect().size * Vector2(0.5, 0.05)
	var target: Vector2 = _player.get_canvas_transform().affine_inverse() * pointer
	var expected: float = _player.global_position.direction_to(target).angle()
	assert_almost_eq(_player.rotation, expected, 0.02)


func test_gamepad() -> void:
	await _open()
	await _axis(JOY_AXIS_LEFT_X, 1.0)
	await seconds(0.5)
	assert_almost_eq(_speed(), _tuning.number("jog.speed_mps"), 0.01)
	await _axis(JOY_AXIS_LEFT_X, 0.5)
	await seconds(0.5)
	assert_between(_speed(), 0.5, _tuning.number("walk.speed_mps"), "half a tilt is a walk")
	await _axis(JOY_AXIS_RIGHT_Y, 1.0)
	await seconds(0.5)
	assert_almost_eq(_player.rotation, PI / 2.0, 0.01, "aims with the right stick")
	assert_gt(_player.camera.offset.y, 50.0)
	await _axis(JOY_AXIS_RIGHT_Y, 0.0)
	await seconds(0.5)
	assert_almost_eq(_player.rotation, 0.0, 0.01, "faces the way it goes again")
	await _axis(JOY_AXIS_LEFT_X, 0.0)
	await seconds(0.5)
	assert_eq(_speed(), 0.0)


func test_the_device_used_last_decides_the_aim() -> void:
	await _open()
	var aim: PlayerAim = _player.get_node("Aim") as PlayerAim
	await _point_at(Vector2(0.9, 0.5))
	assert_true(aim.mouse_used_last)
	await _axis(JOY_AXIS_LEFT_X, 0.1)
	assert_true(aim.mouse_used_last, "a jittering stick changes nothing")
	await _axis(JOY_AXIS_LEFT_X, 0.9)
	assert_false(aim.mouse_used_last)
	await _axis(JOY_AXIS_LEFT_X, 0.0)


func test_dodge_moves_the_player_out_of_harm() -> void:
	await _open()
	var hurtbox: Hurtbox = _player.get_node("Hurtbox") as Hurtbox
	var before: Vector2 = _player.global_position
	Input.action_press(&"dodge")
	await seconds(0.1)
	assert_false(hurtbox.enabled)
	await seconds(1.0)
	Input.action_release(&"dodge")
	assert_true(hurtbox.enabled)
	var moved: Vector2 = _player.global_position - before
	assert_lt(moved.x, 0.0, "steps back when standing still")
	var expected: float = _tuning.number("dodge.distance_m")
	assert_almost_eq(Units.to_metres(moved.length()), expected, 0.4)


func test_control_is_lost_by_locks_and_death() -> void:
	await _open()
	watch_signals(Events.player)
	_player.set_control_lock(&"a", true)
	_player.set_control_lock(&"b", true)
	_player.set_control_lock(&"a", false)
	await hold(&"move_right", 0.3)
	assert_eq(_speed(), 0.0)
	_player.set_control_lock(&"b", false)
	await hold(&"move_right", 0.3)
	assert_gt(_speed(), 1.0)
	HealthComponent.of(_player).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	assert_signal_emit_count(Events.player, "died", 1)
	await hold(&"move_right", 0.5)
	assert_eq(_speed(), 0.0)


func test_a_save_restores_the_player() -> void:
	await _open()
	_player.place(Vector2(100, 200), Layers.Level.ROOF)
	var blow: float = 30.0 / RunMode.current().damage_taken()
	HealthComponent.of(_player).apply_damage(DamageInfo.create(blow, DamageInfo.BLUNT))
	MeterComponent.of(_player, MeterComponent.VIRAL_LOAD).value = 12.0
	assert_true(Services.save.save_game(&"test"))
	_player.place(Vector2.ZERO, Layers.Level.STREET)
	HealthComponent.of(_player).heal(100.0)
	assert_true(Services.save.load_game(&"test"))
	await wait_physics_frames(2)
	_check_restored(_player)

	# A player built after loading, as when the game is loaded from the menu.
	_player.free()
	var again: PlayerController = Extensions.pick(&"scenes", &"player").create() as PlayerController
	sandbox.world.spawn(again, Vector2.ZERO, Layers.Level.STREET)
	await wait_physics_frames(2)
	_check_restored(again)


func _check_restored(player: PlayerController) -> void:
	assert_eq(player.global_position, Vector2(100, 200))
	assert_eq(LevelBody.level_of(player), Layers.Level.ROOF)
	assert_eq(player.get_parent(), sandbox.world.level_container(Layers.Level.ROOF))
	assert_eq(HealthComponent.of(player).health, 70.0)
	assert_eq(MeterComponent.of(player, MeterComponent.VIRAL_LOAD).value, 12.0)
	assert_eq(player.get_viewport().get_camera_2d(), player.camera as Camera2D)


func test_console_commands() -> void:
	await _open()
	Debug.execute("speed 2")
	Debug.execute("tireless")
	Input.action_press(&"sprint")
	await hold(&"move_down", 0.6)
	assert_almost_eq(_speed(), _tuning.number("sprint.speed_mps") * 2.0, 0.01)
	assert_eq(_stamina(), 100.0)
	assert_eq(Debug.execute("overlay player"), "player on")
	await wait_physics_frames(2)
	assert_eq(Debug.execute("overlay player"), "player off")
	Debug.execute("god")
	HealthComponent.of(_player).apply_damage(DamageInfo.create(30.0, DamageInfo.BLUNT))
	assert_eq(HealthComponent.of(_player).health, 100.0)
	Debug.execute("place 5 -2 roof")
	assert_eq(_player.global_position, Vector2(160, -64))
	assert_eq(LevelBody.level_of(_player), Layers.Level.ROOF)


func _key(key: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	await _send(event)


func _axis(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	await _send(event)


## Moves the mouse to a share of the screen, from (0, 0) to (1, 1).
func _point_at(share: Vector2) -> void:
	var viewport: Viewport = _player.get_viewport()
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = (viewport.get_final_transform() * (viewport.get_visible_rect().size * share))
	await _send(event)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await wait_physics_frames(1)
