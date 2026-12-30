extends ScenarioTest
## Aim assistance and the presses that stand for holding, with real input events.


func after_each() -> void:
	for id: StringName in [
		AccessAim.SETTING,
		AccessLongPress.SETTING,
		&"setting.controls.toggle_heavy",
		&"setting.controls.toggle_block"
	]:
		Settings.reset_to_default(id)
	super.after_each()


func _tap(key: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_physics_frames(2)


func _off_by(target: Node2D) -> float:
	var way: Vector2 = target.global_position - sandbox.player.global_position
	return absf(rad_to_deg(Vector2.from_angle(sandbox.player.global_rotation).angle_to(way)))


## Aims 25 degrees beside an infected in plain sight and returns how far off the player ends.
func _aim_beside(level: String, hour: float = 12.0) -> float:
	Settings.set_value(AccessAim.SETTING, level)
	await open_sandbox("infected/yard")
	GameClock.set_time(1, hour)
	var husk: Infected = sandbox.world.find_child("Husk", true, false) as Infected
	husk.set_physics_process(false)
	sandbox.player.global_position = husk.global_position + Vector2(-90, 0)
	var aim: Vector2 = Vector2.from_angle(deg_to_rad(25.0))
	_steer(&"aim_right", &"aim_left", aim.x)
	_steer(&"aim_down", &"aim_up", aim.y)
	await seconds(0.6)
	return _off_by(husk)


func test_aim_assistance_is_off_at_first() -> void:
	assert_almost_eq(await _aim_beside("off"), 25.0, 2.0)


func test_strong_assistance_turns_to_the_target() -> void:
	assert_lt(await _aim_beside("strong"), 2.0)


func test_light_assistance_leaves_a_wide_miss_alone() -> void:
	assert_almost_eq(await _aim_beside("light"), 25.0, 2.0)


func test_assistance_does_not_give_away_what_the_dark_hides() -> void:
	assert_almost_eq(await _aim_beside("strong", 23.5), 25.0, 2.0)


func _add_long_task(needed: float) -> Interactable:
	var task: Interactable = Interactable.new()
	task.hold_seconds = needed
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 30.0
	task.add_child(shape)
	var host: Node2D = Node2D.new()
	host.add_to_group(Groups.ENTITY)
	host.add_child(LevelBody.new())
	host.add_child(task)
	host.position = sandbox.player.global_position
	sandbox.world.add_child(host)
	await wait_physics_frames(4)
	return task


func test_one_press_finishes_a_long_action() -> void:
	Settings.set_value(AccessLongPress.SETTING, true)
	await open_sandbox("player/course")
	var task: Interactable = await _add_long_task(0.5)
	watch_signals(task)
	await _tap(KEY_E)
	assert_true(Input.is_action_pressed(&"interact"), "still held")
	await seconds(0.7)
	assert_signal_emit_count(task, "interacted", 1)
	assert_false(Input.is_action_pressed(&"interact"), "and let go of when done")


func test_a_second_press_stops_it() -> void:
	Settings.set_value(AccessLongPress.SETTING, true)
	await open_sandbox("player/course")
	var task: Interactable = await _add_long_task(0.5)
	watch_signals(task)
	await _tap(KEY_E)
	await _tap(KEY_E)
	await seconds(0.7)
	assert_signal_not_emitted(task, "interacted")


func test_a_heavy_attack_with_two_presses() -> void:
	Settings.set_value(&"setting.controls.toggle_heavy", true)
	await open_sandbox("combat/training")
	var melee: MeleeAttacker = MeleeAttacker.of(sandbox.player)
	watch_signals(melee)
	await _tap(KEY_T)
	assert_eq(melee.state, MeleeAttacker.State.CHARGE)
	await _tap(KEY_T)
	assert_signal_emit_count(melee, "move_started", 1)
	await seconds(1.5)
	await _tap(KEY_T)
	melee.cancel()
	await seconds(0.6)
	assert_false(Input.is_action_pressed(&"attack_heavy"), "nothing is left to hold")


func test_the_guard_stays_up_after_one_press() -> void:
	Settings.set_value(&"setting.controls.toggle_block", true)
	UiBindings.bind(&"block", UiBindings.decode("key:%d" % KEY_B))
	await open_sandbox("combat/training")
	await _tap(KEY_B)
	await seconds(0.3)
	assert_true(MeleeAttacker.of(sandbox.player).is_blocking())
	await _tap(KEY_B)
	await seconds(0.3)
	assert_false(MeleeAttacker.of(sandbox.player).is_blocking())
	UiBindings.reset()
