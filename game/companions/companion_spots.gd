class_name CompanionSpots
extends RefCounted
## Finds places to stand: beside the player, out of sight, and at home. Changes nothing.

const BODY_RADIUS: float = 11.0
const RAYS: int = 8


## Whether the ground under a point is in the world. Outside of maps, as in most sandboxes, it
## always is.
static func is_loaded(tree: SceneTree, at: Vector2, level: Layers.Level) -> bool:
	var is_on_map: bool = false
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if not location.bounds().has_point(at):
			continue
		is_on_map = true
		for chunk: MapChunk in WorldStreamer.current(tree).chunks():
			if chunk.location == location and chunk.is_built and chunk.part.level == level:
				if location.chunk_bounds(chunk.part.chunk).has_point(at):
					return true
	return not is_on_map


static func is_area_loaded(tree: SceneTree, area: Rect2, level: Layers.Level) -> bool:
	for corner: Vector2 in [
		area.position,
		area.end,
		Vector2(area.end.x, area.position.y),
		Vector2(area.position.x, area.end.y)
	]:
		# A point on the far edge belongs to the next cell.
		if not is_loaded(tree, corner.move_toward(area.get_center(), 4.0), level):
			return false
	return true


## The nearest free place around a point, or the point itself.
static func beside(
	near: Node2D, at: Vector2, level: Layers.Level, from_m: float, who: Npc = null
) -> Vector2:
	var probe: TraversalProbe = TraversalProbe.new(near, BODY_RADIUS)
	var furthest: float = Content.tuning(&"companions").number("catch_up.search_m")
	var distance: float = from_m
	while distance <= furthest:
		for turn: int in 12:
			var spot: Vector2 = at + Vector2.from_angle(turn * TAU / 12.0) * Units.m(distance)
			if _is_taken(near, spot, who):
				continue
			if probe.can_stand(spot, level) and SightQuery.is_clear(near, at, spot, level):
				if walk_length(near, spot, at, level) < Units.m(furthest * 2.0):
					return spot
		distance += 0.5
	return at


## Whether a companion stands there, other than the one who wants to.
static func _is_taken(near: Node2D, spot: Vector2, who: Npc) -> bool:
	var system: CompanionSystem = CompanionSystem.current(near.get_tree())
	var apart: float = Units.m(Content.tuning(&"companions").number("follow.apart_m"))
	return system.everybody().any(
		func(state: CompanionState) -> bool:
			return (
				state.is_present()
				and state.body != who
				and state.body.global_position.distance_to(spot) < apart
			)
	)


## The length of the way on foot, or INF when there is none.
static func walk_length(near: Node2D, from: Vector2, to: Vector2, level: Layers.Level) -> float:
	var map: RID = near.get_world_2d().navigation_map
	var layers: int = Layers.nav_bit(Layers.NavKind.WALK, level)
	var path: PackedVector2Array = NavigationServer2D.map_get_path(map, from, to, true, layers)
	if path.is_empty():
		# Without any navigation, as in plain sandboxes, people walk straight.
		var has_map: bool = not near.get_tree().get_nodes_in_group(MapLocation.GROUP).is_empty()
		return INF if has_map else from.distance_to(to)
	if path[-1].distance_to(to) > Units.PER_METRE:
		return INF
	var length: float = from.distance_to(path[0])
	for index: int in range(1, path.size()):
		length += path[index - 1].distance_to(path[index])
	return length


## The best corner to disappear into: walls on many sides, and not far.
static func hiding_place(body: Node2D) -> Vector2:
	var tuning: TuningTable = Content.tuning(&"companions")
	var level: Layers.Level = LevelBody.level_of(body)
	var probe: TraversalProbe = TraversalProbe.new(body, BODY_RADIUS)
	var from: Vector2 = body.global_position
	var reach: int = tuning.integer("hide.search_m")
	var ranked: Array[Array] = []
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var at: Vector2 = from + Vector2(x, y) * Units.PER_METRE
			var distance: float = Vector2(x, y).length()
			if distance > reach or not probe.can_stand(at, level):
				continue
			var worth: float = _cover(body, at, level, Units.m(tuning.number("hide.ray_m")))
			ranked.append([worth - distance * tuning.number("hide.per_metre"), at])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as float) > (b[0] as float))
	# Paths are slow to find, so only the best are tried.
	for entry: Array in ranked.slice(0, 12):
		if walk_length(body, from, entry[1] as Vector2, level) < Units.m(reach * 1.6):
			return entry[1]
	return from


## Free cells inside a building, away from its doors and from what the player uses.
static func indoors(
	near: Node2D, area: Rect2, level: Layers.Level, doors: Array[Vector2]
) -> Array[Vector2]:
	var tuning: TuningTable = Content.tuning(&"companions")
	var probe: TraversalProbe = TraversalProbe.new(near, BODY_RADIUS)
	var from_doors: float = Units.m(tuning.number("home.from_doors_m"))
	var result: Array[Vector2] = []
	var size: Vector2i = Vector2i((area.size / Units.PER_METRE).round())
	for y: int in size.y:
		for x: int in size.x:
			var at: Vector2 = area.position + (Vector2(x, y) + Vector2.ONE * 0.5) * Units.PER_METRE
			if not probe.can_stand(at, level) or _is_beside_a_thing(near, at, level):
				continue
			if doors.any(func(door: Vector2) -> bool: return door.distance_to(at) < from_doors):
				continue
			result.append(at)
	return result


## How many of the directions around a place are closed.
static func _cover(near: Node2D, at: Vector2, level: Layers.Level, reach: float) -> float:
	var closed: float = 0.0
	for turn: int in RAYS:
		var end: Vector2 = at + Vector2.from_angle(turn * TAU / RAYS) * reach
		if not SightQuery.is_clear(near, at, end, level):
			closed += 1.0
	return closed


static func _is_beside_a_thing(near: Node2D, at: Vector2, level: Layers.Level) -> bool:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(Content.tuning(&"companions").number("home.from_things_m"))
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, at)
	query.collision_mask = Layers.bit(Layers.Category.INTERACTABLE, level)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit: Dictionary in near.get_world_2d().direct_space_state.intersect_shape(query):
		# People move out of the way, furniture does not.
		if not Components.entity_of(hit["collider"] as Node) is Npc:
			return true
	return false
