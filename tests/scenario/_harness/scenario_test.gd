class_name ScenarioTest
extends GutTest
## Base of scenario tests: opens a sandbox and drives it with input actions.
## Scenarios run at a fixed 60 frames per second, much faster than real time.

var sandbox: Sandbox = null
## Finds its way, uses things and fights. See docs/features/bot.md.
var bot: Bot = null


func after_each() -> void:
	Bot.let_go()
	sandbox = null
	bot = null
	Services.save.reset()


func open_sandbox(sandbox_name: String) -> Sandbox:
	sandbox = Bot.load_sandbox(sandbox_name)
	assert_not_null(sandbox, "sandbox %s exists" % sandbox_name)
	bot = Bot.new(get_tree())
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
	return await bot.walk_to(target, reach, time_limit)


func _steer(positive: StringName, negative: StringName, amount: float) -> void:
	Bot.push(positive, negative, amount)
