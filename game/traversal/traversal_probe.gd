class_name TraversalProbe
extends RefCounted
## Looks at the world around a character and plans the move that fits. Changes nothing, so the
## guide, the player and the infected can all ask.

## Distance between two looks along a line, in world units.
const STEP: float = 4.0
const POINT: float = 1.5
const MAX_HITS: int = 16

var body_radius: float = 11.0

var _body: Node2D = null
var _tuning: TuningTable = Content.tuning(&"traversal")
var _circle: CircleShape2D = CircleShape2D.new()
var _query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()


func _init(body: Node2D, radius: float) -> void:
	_body = body
	body_radius = radius
	_query.shape = _circle


## The vault or jump straight ahead. `max_gap_m` is how far this character can leap; 0 means
## that it only vaults.
func ahead(
	from: Vector2, direction: Vector2, level: Layers.Level, max_gap_m: float
) -> TraversalMove:
	var reach: float = body_radius + Units.m(_tuning.number("reach_m"))
	var max_gap: float = 0.0
	if max_gap_m > 0.0:
		max_gap = Units.m(max_gap_m + _tuning.number("jump.slack_m"))
	var gap: float = 0.0
	var low: float = 0.0
	var at: float = body_radius
	# Nothing further away than this can be reached by any move.
	var furthest: float = reach + max_gap + Units.m(_tuning.number("jump.max_low_m")) * 2.0
	while at < furthest:
		at += STEP
		var point: Vector2 = from + direction * at
		var here: int = blockers(point, level, POINT)
		if gap + low == 0.0 and here == 0:
			if at > reach:
				return TraversalMove.refused(&"", TraversalMove.NOTHING, from)
			continue
		if _has(here, Layers.Category.SOLID):
			var kind: StringName = TraversalMove.JUMP if gap > 0.0 else TraversalMove.VAULT
			var why: StringName = TraversalMove.BLOCKED
			return TraversalMove.refused(kind if gap + low > 0.0 else &"", why, from)
		if _has(here, Layers.Category.GAP):
			gap += STEP
		elif _has(here, Layers.Category.LOW):
			low += STEP
		if gap > max_gap:
			return TraversalMove.refused(TraversalMove.JUMP, TraversalMove.TOO_WIDE, from)
		var most_low: String = "jump.max_low_m" if gap > 0.0 else "vault.max_depth_m"
		if low > Units.m(_tuning.number(most_low)) + STEP:
			return TraversalMove.refused(TraversalMove.VAULT, TraversalMove.TOO_THICK, from)
		if here == 0 and can_stand(point, level):
			var kind: StringName = TraversalMove.JUMP if gap > 0.0 else TraversalMove.VAULT
			var margin: float = Units.m(_tuning.number("landing_margin_m"))
			var landing: Vector2 = point + direction * margin
			return TraversalMove.create(
				kind, from, landing if can_stand(landing, level) else point, level
			)
	if gap > 0.0:
		return TraversalMove.refused(TraversalMove.JUMP, TraversalMove.TOO_WIDE, from)
	return TraversalMove.refused(TraversalMove.VAULT, TraversalMove.BLOCKED, from)


## Down from the edge of a roof to the street in front of it.
func drop(from: Vector2, direction: Vector2, level: Layers.Level) -> TraversalMove:
	if level != Layers.Level.ROOF:
		return TraversalMove.refused(&"", TraversalMove.NOTHING, from)
	var reach: float = body_radius + Units.m(_tuning.number("reach_m") + 1.0)
	var furthest: float = reach + Units.m(_tuning.number("drop.reach_m"))
	var is_over_edge: bool = false
	var at: float = body_radius
	while at < furthest:
		at += STEP
		var point: Vector2 = from + direction * at
		var here: int = blockers(point, level, POINT)
		if _has(here, Layers.Category.SOLID):
			break
		is_over_edge = is_over_edge or _has(here, Layers.Category.GAP)
		if not is_over_edge and at > reach:
			return TraversalMove.refused(&"", TraversalMove.NOTHING, from)
		if is_over_edge and can_stand(point, Layers.Level.STREET):
			var move: TraversalMove = TraversalMove.create(TraversalMove.DROP, from, point, level)
			move.level_to = Layers.Level.STREET
			return move
	return TraversalMove.refused(TraversalMove.DROP, TraversalMove.NO_GROUND, from)


## Up or across to the first roof along the aim.
func grapple(from: Vector2, direction: Vector2, level: Layers.Level) -> TraversalMove:
	var kind: StringName = TraversalMove.GRAPPLE
	var is_on_roof: bool = level == Layers.Level.ROOF
	# There is no sky below ground or inside a building.
	var is_covered: bool = not is_on_roof and floor_at(from, Layers.Level.ROOF)
	if level == Layers.Level.BELOW or is_covered:
		return TraversalMove.refused(kind, TraversalMove.NO_HOLD, from)
	var crossed_gap: bool = not is_on_roof
	var at: float = Units.m(_tuning.number("grapple.min_m"))
	var furthest: float = Units.m(_tuning.number("grapple.reach_m"))
	while at <= furthest:
		var point: Vector2 = from + direction * at
		at += STEP
		var here: int = blockers(point, Layers.Level.ROOF, POINT)
		if is_on_roof and _has(here, Layers.Category.SOLID):
			break
		crossed_gap = crossed_gap or _has(here, Layers.Category.GAP)
		if crossed_gap and can_stand(point, Layers.Level.ROOF):
			var move: TraversalMove = TraversalMove.create(kind, from, point, level)
			move.level_to = Layers.Level.ROOF
			return move
	return TraversalMove.refused(kind, TraversalMove.NO_HOLD, from)


## Whether the character fits here with ground under its feet.
func can_stand(at: Vector2, level: Layers.Level) -> bool:
	return blockers(at, level, body_radius) == 0 and floor_at(at, level)


## Whether a map has floor here. The street goes on where no map says anything.
func floor_at(at: Vector2, level: Layers.Level) -> bool:
	var is_on_a_map: bool = false
	for node: Node in _body.get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if not location.bounds().has_point(at):
			continue
		# In a region the ground lies below every place, so the first map is not the only one.
		is_on_a_map = true
		var cell: Vector2i = location.world_to_cell(at)
		var chunk: Vector2i = Vector2i((Vector2(cell) / MapPart.CELLS).floor())
		for part: MapPart in location.parts_in(chunk):
			if part.level == level:
				var inside: Vector2i = cell % MapPart.CELLS
				if part.ground[inside.y].unicode_at(inside.x) != MapPart.NO_TILE:
					return true
	return level == Layers.Level.STREET and not is_on_a_map


## The categories that keep a character out of a circle, one bit for each. Glass that has not
## been smashed counts as a wall.
func blockers(at: Vector2, level: Layers.Level, radius: float) -> int:
	_circle.radius = radius
	_query.transform = Transform2D(0.0, at)
	_query.collision_mask = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP], level
	)
	var found: int = 0
	var space: PhysicsDirectSpaceState2D = _body.get_world_2d().direct_space_state
	for hit: Dictionary in space.intersect_shape(_query, MAX_HITS):
		var thing: CollisionObject2D = hit["collider"]
		if thing is MapWindow and not (thing as MapWindow).is_smashed:
			found |= 1 << Layers.Category.SOLID
			continue
		for category: Layers.Category in [
			Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP
		]:
			if thing.collision_layer & Layers.bit(category, level):
				found |= 1 << category
	return found


func _has(found: int, category: Layers.Category) -> bool:
	return found & (1 << category) != 0
