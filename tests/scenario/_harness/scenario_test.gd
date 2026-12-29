class_name ScenarioTest
extends GutTest
## Base of scenario tests: opens a sandbox and drives it with input actions.
## Scenarios run at a fixed 60 frames per second, much faster than real time.

var sandbox: Sandbox = null


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	sandbox = null
	Services.save.reset()


func open_sandbox(sandbox_name: String) -> Sandbox:
	var path: String = SandboxIndex.find(sandbox_name)
	assert_ne(path, "", "sandbox %s exists" % sandbox_name)
	sandbox = (load(path) as PackedScene).instantiate() as Sandbox
	add_child_autofree(sandbox)
	await wait_physics_frames(3)
	return sandbox


func seconds(amount: float) -> void:
	await wait_physics_frames(maxi(roundi(amount * Engine.physics_ticks_per_second), 1))


func press(action: StringName) -> void:
	Input.action_press(action)
	await wait_physics_frames(2)
	Input.action_release(action)
	await wait_physics_frames(2)


func hold(action: StringName, amount: float) -> void:
	Input.action_press(action)
	await seconds(amount)
	Input.action_release(action)


## Steers the player in a straight line. Returns false if it does not arrive in time.
func walk_to(target: Vector2, reach: float = 6.0, time_limit: float = 10.0) -> bool:
	var frames_left: int = roundi(time_limit * Engine.physics_ticks_per_second)
	while sandbox.player.global_position.distance_to(target) > reach and frames_left > 0:
		var direction: Vector2 = sandbox.player.global_position.direction_to(target)
		_steer(&"move_right", &"move_left", direction.x)
		_steer(&"move_down", &"move_up", direction.y)
		await wait_physics_frames(1)
		frames_left -= 1
	_steer(&"move_right", &"move_left", 0.0)
	_steer(&"move_down", &"move_up", 0.0)
	return frames_left > 0


func _steer(positive: StringName, negative: StringName, amount: float) -> void:
	Input.action_release(negative if amount > 0.0 else positive)
	if amount == 0.0:
		Input.action_release(negative)
	else:
		Input.action_press(positive if amount > 0.0 else negative, absf(amount))
