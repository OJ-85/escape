class_name RiverPilot
extends RefCounted
## Steers the boat with the same inputs as a person: along a list of places, with the engine
## that each stretch calls for.

## South of the island, past the rocks, and through the gap in the boom.
const SOUTH: Array[Vector3] = [
	Vector3(30, 22, 0),
	Vector3(44, 26, 0),
	Vector3(64, 26, 0),
	Vector3(80, 21, 0),
	Vector3(97, 21, 0),
	Vector3(124, 22, 0),
	Vector3(146, 29, 0),
	Vector3(168, 32.5, 0),
	Vector3(190, 34, 0),
	Vector3(206, 32.5, 0),
	Vector3(212, 34.5, 0),
	Vector3(222, 33.5, 0),
	Vector3(238, 28, 0),
	Vector3(262, 22, 0),
	Vector3(290, 14, 0),
	Vector3(318, 16, 0),
	Vector3(334, 15.8, 0),
	Vector3(346, 17, 1),
	Vector3(380, 22, 1),
]

## Round the backwater.
const BUOYS: Array[Vector3] = [
	Vector3(24.5, 24.5, 1), Vector3(44.5, 14.5, 1), Vector3(64.5, 24.5, 1), Vector3(44.5, 34.5, 1)
]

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
