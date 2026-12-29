class_name RiverPilot
extends RefCounted
## Steers the boat with the same inputs as a person: along a list of places, with the engine
## that each stretch calls for.

var _tree: SceneTree = null
var _run: RiverRun = null


func _init(tree: SceneTree) -> void:
	_tree = tree
	_run = RiverRun.current(tree)


## Goes through the places, in metres from the corner of the course. A third number of 1 means
## full ahead, and it also opens up when it is found. Returns true when the trip has ended.
func follow(places: Array[Vector3], time_limit: float) -> bool:
	var frames: int = roundi(time_limit * Engine.physics_ticks_per_second)
	var corner: Vector2 = _run.course.bounds().position
	var index: int = 0
	while frames > 0 and _run.is_open():
		frames -= 1
		if not is_instance_valid(_run.boat):
			break
		var place: Vector3 = places[index]
		var goal: Vector2 = corner + Vector2(place.x, place.y) * Units.PER_METRE
		var way: Vector2 = _run.boat.global_position.direction_to(goal)
		Bot.push(&"move_right", &"move_left", way.x)
		Bot.push(&"move_down", &"move_up", way.y)
		if place.z > 0.0 or _is_hunted():
			Input.action_press(&"sprint")
		else:
			Input.action_release(&"sprint")
		if _run.boat.global_position.distance_to(goal) < Units.m(3.0):
			index = mini(index + 1, places.size() - 1)
		await _tree.physics_frame
	Bot.let_go()
	return not _run.is_open()


func _is_hunted() -> bool:
	return _run.course.craft.any(
		func(craft: RiverPatrol) -> bool: return craft.alert == HumanMachine.Alert.CERTAIN
	)
