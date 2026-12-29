class_name RiverPilot
extends RefCounted
## Steers the boat with the same inputs as a person: along a list of places, with the engine
## that each stretch calls for.

## How a person might steer: with care, or with the throttle open all the way.
enum Style { CAREFUL, RECKLESS }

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

var style: Style = Style.CAREFUL
## How far off the line they are at worst, in metres.
var wobble_m: float = 0.0

var _tree: SceneTree = null
var _run: RiverRun = null
var _held_frames: int = 0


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
		var off: float = sin(frames / 130.0) * Units.m(wobble_m)
		var aim: Vector2 = goal + _run.boat.global_position.direction_to(goal).orthogonal() * off
		var way: Vector2 = _dodge(_run.boat.global_position.direction_to(aim))
		Bot.push(&"move_right", &"move_left", way.x)
		Bot.push(&"move_down", &"move_up", way.y)
		_set_throttle(place.z > 0.0)
		# Whoever was driven past a place does not go back for it, except for a buoy.
		var is_past: bool = _run.boat.global_position.x > goal.x and not _run.is_harmless()
		if is_past or _run.boat.global_position.distance_to(goal) < Units.m(3.0):
			index = mini(index + 1, places.size() - 1)
		await _tree.physics_frame
	Bot.let_go()
	return not _run.is_open()


func _set_throttle(is_free: bool) -> void:
	var alarm: RiverAlarm = _run.alarm
	var is_open: bool = is_free or style == Style.RECKLESS or _is_hunted()
	var is_quiet: bool = false
	if style == Style.CAREFUL and not is_free:
		# Breaks away, but lets go before the whole river knows, and then lies still.
		is_open = is_open and alarm.level < 0.9
		is_quiet = alarm.is_raised and not _is_hunted()
	Bot.push(&"sprint", &"crouch", 1.0 if is_open else (-1.0 if is_quiet else 0.0))


## Whoever does not get on any more goes ahead and not around.
func _is_held() -> bool:
	if _run.boat.get_real_velocity().length() > Units.m(1.0):
		_held_frames = 0
	else:
		_held_frames += 1
	return _held_frames > 90


## Steers around what drifts in the way, as anybody does who sees it coming.
func _dodge(way: Vector2) -> Vector2:
	var at: Vector2 = _run.boat.global_position
	var nearest: float = Units.m(11.0)
	var result: Vector2 = way
	for thing: Flotsam in _run.course.flotsam:
		var to: Vector2 = thing.global_position - at
		var ahead: float = to.dot(way)
		var side: float = to.dot(way.orthogonal())
		if ahead > 0.0 and ahead < nearest and absf(side) < Units.m(2.2):
			nearest = ahead
			result = way.rotated(0.6 if side < 0.0 else -0.6)
	if style == Style.CAREFUL and not _is_hunted() and not _is_held():
		result = (result + _give_room(at)).normalized()
	return result


## Keeps away from the lamps of the craft, which can be seen from afar.
func _give_room(at: Vector2) -> Vector2:
	var room: Vector2 = Vector2.ZERO
	for craft: RiverPatrol in _run.course.craft:
		var away: Vector2 = at - craft.global_position
		var share: float = 1.0 - away.length() / Units.m(14.0)
		if share > 0.0:
			room += away.normalized() * share * 1.2
	return room


func _is_hunted() -> bool:
	return _run.course.craft.any(
		func(craft: RiverPatrol) -> bool: return craft.alert == HumanMachine.Alert.CERTAIN
	)
