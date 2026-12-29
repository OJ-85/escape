class_name HumanTactics
extends RefCounted
## Finds places to fight from: behind a wall with a corner to shoot around, or to the side of a
## target that others keep busy. Casts rays and searches paths, so ask once and keep the answer.

const NOWHERE: Vector2 = Vector2.INF


## Somewhere hidden from the threat, and beside it a spot to shoot from.
class Cover:
	var hide: Vector2 = NOWHERE
	var peek: Vector2 = NOWHERE


## The nearest cover, or null. `taken` are places that mates have claimed, and `flanks` those
## from which others will shoot: the front is held from another direction.
static func find_cover(
	body: Human, threat: Vector2, taken: Array[Vector2], flanks: Array[Vector2]
) -> Cover:
	var tuning: TuningTable = Content.tuning(&"humans")
	var here: Vector2 = body.global_position
	var near: float = Units.m(body.traits.near_m)
	var far: float = Units.m(body.traits.far_m + tuning.number("cover.further_m"))
	var places: Array[Vector2] = []
	for ring_m: float in tuning.numbers("cover.rings_m"):
		var count: int = tuning.integer("cover.directions")
		for index: int in count:
			var place: Vector2 = here + Vector2.from_angle(TAU * index / count) * Units.m(ring_m)
			var gap: float = place.distance_to(threat)
			if gap < near or gap > far or _is_taken(place, taken):
				continue
			if flanks.any(func(spot: Vector2) -> bool: return not is_beside(threat, place, spot)):
				continue
			if not _is_open(body, place, threat):
				places.append(place)
	places.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return here.distance_squared_to(a) < here.distance_squared_to(b)
	)
	var tries: int = tuning.integer("cover.tries")
	for place: Vector2 in places:
		var cover: Cover = Cover.new()
		cover.hide = place
		cover.peek = _peek_beside(body, place, threat)
		if cover.peek == NOWHERE:
			continue
		if _length(way_to(body, place)) <= Units.m(tuning.number("cover.walk_m")):
			return cover
		tries -= 1
		if tries <= 0:
			break
	return null


## Whether cover still hides from the threat and still has a view of it.
static func is_good(body: Human, cover: Cover, threat: Vector2) -> bool:
	return not _is_open(body, cover.hide, threat) and _is_open(body, cover.peek, threat)


## Whether two places are so far apart around a target that it cannot hide from both.
static func is_beside(target: Vector2, one: Vector2, other: Vector2) -> bool:
	var angle: float = angle_difference(target.angle_to_point(one), target.angle_to_point(other))
	var enough: float = Content.tuning(&"humans").number("flank.enough_degrees")
	return absf(angle) >= deg_to_rad(enough)


## A place with a view of the target, well to the side of the line on which the others hold it.
## `side` is 1 or -1, and only a preference, so that two of them do not go the same way. The way
## there is chosen to be out of the target's sight as far as possible.
static func find_flank(body: Human, target: Vector2, holder: Vector2, side: float) -> Vector2:
	var tuning: TuningTable = Content.tuning(&"humans")
	var line: float = target.angle_to_point(holder)
	var best: Vector2 = NOWHERE
	var least: float = INF
	var angles: Array[float] = tuning.numbers("flank.degrees")
	for ring_m: float in tuning.numbers("flank.rings_m"):
		for degrees: float in angles + angles.map(func(angle: float) -> float: return -angle):
			var way: Vector2 = Vector2.from_angle(line + deg_to_rad(degrees) * side)
			var place: Vector2 = target + way * Units.m(ring_m)
			if not _is_open(body, place, target):
				continue
			var path: PackedVector2Array = way_to(body, place)
			var cost: float = _length(path) + _seen_length(body, path, target)
			# Nobody runs past the muzzle of the one they go around.
			if _gap(path, target) < Units.m(body.traits.near_m):
				cost *= 4.0
			if degrees < 0.0:
				cost *= tuning.number("flank.other_side_cost")
			if cost < least:
				least = cost
				best = place
	return best


## The way to a place, empty when there is none.
static func way_to(body: Human, place: Vector2) -> PackedVector2Array:
	var path: PackedVector2Array = NavigationServer2D.map_get_path(
		body.get_world_2d().navigation_map,
		body.global_position,
		place,
		true,
		Layers.nav_bit(Layers.NavKind.WALK, body.level())
	)
	if path.is_empty() or path[path.size() - 1].distance_to(place) > Units.PER_METRE * 0.3:
		return PackedVector2Array()
	return path


static func _peek_beside(body: Human, place: Vector2, threat: Vector2) -> Vector2:
	var across: Vector2 = place.direction_to(threat).orthogonal()
	for step_m: float in Content.tuning(&"humans").numbers("cover.peek_m"):
		for side: float in [1.0, -1.0]:
			var peek: Vector2 = place + across * side * Units.m(step_m)
			if _is_open(body, peek, threat) and _is_open(body, place, peek):
				return peek
	return NOWHERE


## Nothing solid between two places. Only walls stop shots, so low things are no cover.
static func _is_open(body: Human, from: Vector2, to: Vector2) -> bool:
	return SightQuery.is_clear(body, from, to, body.level())


static func _is_taken(place: Vector2, taken: Array[Vector2]) -> bool:
	return taken.any(
		func(other: Vector2) -> bool: return other.distance_to(place) < Units.PER_METRE
	)


static func _length(path: PackedVector2Array) -> float:
	if path.is_empty():
		return INF
	var result: float = 0.0
	for index: int in range(1, path.size()):
		result += path[index - 1].distance_to(path[index])
	return result


## How near a way comes to a place.
static func _gap(path: PackedVector2Array, place: Vector2) -> float:
	var result: float = INF
	for index: int in range(1, path.size()):
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
			place, path[index - 1], path[index]
		)
		result = minf(result, nearest.distance_to(place))
	return result


## How much of a way the target can look at.
static func _seen_length(body: Human, path: PackedVector2Array, target: Vector2) -> float:
	var result: float = 0.0
	for index: int in range(1, path.size()):
		var middle: Vector2 = (path[index - 1] + path[index]) / 2.0
		if _is_open(body, middle, target):
			result += path[index - 1].distance_to(path[index])
	return result
