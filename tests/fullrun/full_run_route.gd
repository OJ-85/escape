class_name FullRunRoute
extends RefCounted
## What one way out adds to the main story. The five of them extend this.

var id: StringName = &""
var _run: FullRunMain = null
var _me: FullRunBot = null
var _tree: SceneTree = null


func _init(run: FullRunMain, bot: FullRunBot) -> void:
	_run = run
	_me = bot
	_tree = bot.tree


## Steps to take while the player is in a region anyway, as name and Callable.
func steps_in(_region: StringName) -> Array[Array]:
	return []


## What is left once the main story has reached the Buffer, up to the ending.
func last_steps() -> Array[Array]:
	return []


func _choose() -> bool:
	return await _run._choose(id)


func _go_to(region: StringName) -> Callable:
	return func() -> bool: return await _run._travel_to(region)


func _has(flag: StringName) -> bool:
	return QuestLog.current(_tree).has_flag(flag)


## True for a moment after which the ending is on the screen.
func _is_out() -> bool:
	return await _me.bot.wait_until(
		func() -> bool: return GameFlow.state == GameFlow.State.ENDING, 10.0
	)


## Starts the last step in the region where it happens.
func _set_out() -> bool:
	return await _run._set_out(id)


func _finale_stage() -> StringName:
	return QuestLog.current(_tree).stage_of(RouteDef.find(id).finale)
