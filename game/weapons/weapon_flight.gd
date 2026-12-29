class_name WeaponFlight
extends RefCounted
## The way of a thrown object through the air, over all three height levels. The aiming line and
## the object itself both follow one of these, so it lands where the line ended.
##
## Heights are in metres above the street. A roof is at LEVEL_HEIGHT.

const LEVEL_HEIGHT: float = 3.0
const HAND_HEIGHT: float = 1.4
## Bodies are hit below this height above their floor.
const BODY_HEIGHT: float = 1.8
const GRAVITY: float = 9.8
const STEP: float = 1.0 / 60.0
const LONGEST: float = 6.0
## Higher and higher throws that are tried until one gets there, in metres above the lowest.
const LOBS: Array[float] = [0.0, 1.0, 2.5, 4.5, 7.0]
## Keeps an object that hit a wall on the near side of it.
const WALL_GAP: float = 5.0

var position: Vector2 = Vector2.ZERO
var height: float = 0.0
var level: Layers.Level = Layers.Level.STREET
var has_landed: bool = false
## Something solid stopped it on the way. It still falls to the ground.
var is_blocked: bool = false
## Where it was after each step, for drawing.
var path: PackedVector2Array = []
## Any node in the world, for asking about walls. The object itself takes this over.
var near: Node2D = null

var _velocity: Vector2 = Vector2.ZERO
var _rise: float = 0.0


## The lowest throw that reaches a place, or the lowest of all when none does. `world_node` is
## any node in the world.
static func plan(world_node: Node2D, from: Vector2, on: Layers.Level, to: Vector2) -> WeaponFlight:
	var goal: Layers.Level = level_at(world_node, from, on, to)
	for lob: float in LOBS:
		var trial: WeaponFlight = _create(world_node, from, on, to, goal, lob)
		trial.finish()
		if trial.level == goal and trial.position.distance_to(to) < Units.m(0.3):
			return _create(world_node, from, on, to, goal, lob)
		if goal == on:
			break
	return _create(world_node, from, on, to, goal, 0.0)


## The level a throw is meant for: from a roof down beside it, or up to a roof whose walls are in
## the way. Nobody throws through the ceiling over their own head.
static func level_at(
	world_node: Node2D, from: Vector2, on: Layers.Level, to: Vector2
) -> Layers.Level:
	if on == Layers.Level.BELOW:
		return on
	var tree: SceneTree = world_node.get_tree()
	var is_over_roof: bool = has_floor(tree, Layers.Level.ROOF, to)
	if on == Layers.Level.ROOF:
		return on if is_over_roof else Layers.Level.STREET
	if is_over_roof and not has_floor(tree, Layers.Level.ROOF, from):
		if not wall_between(world_node, from, to, on).is_empty():
			return Layers.Level.ROOF
	return on


## Whether something that falls stops here. Only roofs have edges to fall from.
static func has_floor(tree: SceneTree, on: Layers.Level, at: Vector2) -> bool:
	if on != Layers.Level.ROOF:
		return true
	for node: Node in tree.get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if not location.bounds().has_point(at):
			continue
		var cell: Vector2i = location.world_to_cell(at)
		var chunk: Vector2i = Vector2i((Vector2(cell) / MapPart.CELLS).floor())
		for part: MapPart in location.parts_in(chunk):
			var inside: Vector2i = cell - part.chunk * MapPart.CELLS
			if part.level == on and inside.y < part.ground.size():
				var row: String = part.ground[inside.y]
				if inside.x < row.length() and row.unicode_at(inside.x) != MapPart.NO_TILE:
					return true
	return false


## The first solid thing between two places, as from intersect_ray.
static func wall_between(
	world_node: Node2D, from: Vector2, to: Vector2, on: Layers.Level
) -> Dictionary:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, to, Layers.bit(Layers.Category.SOLID, on)
	)
	return world_node.get_world_2d().direct_space_state.intersect_ray(query)


static func _create(
	world_node: Node2D, from: Vector2, on: Layers.Level, to: Vector2, goal: Layers.Level, lob: float
) -> WeaponFlight:
	var flight: WeaponFlight = WeaponFlight.new()
	flight.near = world_node
	flight.position = from
	flight.level = on
	flight.height = floor_height(on) + HAND_HEIGHT
	var end: float = floor_height(goal)
	# Low enough to stay under a ceiling, and so to be stopped by walls.
	var arch: float = minf(0.3 + 0.06 * Units.to_metres(from.distance_to(to)), 1.3)
	var top: float = maxf(flight.height, end) + arch + lob
	var seconds: float = (
		sqrt(2.0 * (top - flight.height) / GRAVITY) + sqrt(2.0 * (top - end) / GRAVITY)
	)
	flight._rise = sqrt(2.0 * GRAVITY * (top - flight.height))
	flight._velocity = (to - from) / seconds
	flight.path = [from]
	return flight


static func floor_height(on: Layers.Level) -> float:
	return (on - Layers.Level.STREET) * LEVEL_HEIGHT


func height_over_floor() -> float:
	return height - floor_height(level)


## Moves on by one step, until it has landed.
func step(seconds: float = STEP) -> void:
	if has_landed:
		return
	var before: float = height
	height += _rise * seconds - 0.5 * GRAVITY * seconds * seconds
	_rise -= GRAVITY * seconds
	if level == Layers.Level.STREET and height >= LEVEL_HEIGHT:
		level = Layers.Level.ROOF
	var share: float = 1.0
	var ground: float = floor_height(level)
	if height <= ground and _rise < 0.0:
		if has_floor(near.get_tree(), level, position):
			has_landed = true
			share = clampf((before - ground) / maxf(before - height, 0.0001), 0.0, 1.0)
			height = ground
		else:
			level = Layers.Level.STREET
	_move(_velocity * seconds * share)
	path.append(position)


## Flies to the end at once, for the aiming line.
func finish() -> void:
	for _step: int in ceili(LONGEST / STEP):
		step()
		if has_landed:
			return


## Loses all speed along the ground, as after hitting somebody.
func stop() -> void:
	_velocity = Vector2.ZERO
	_rise = minf(_rise, 0.0)


func _move(way: Vector2) -> void:
	if way == Vector2.ZERO:
		return
	var wall: Dictionary = wall_between(near, position, position + way, level)
	if wall.is_empty():
		position += way
		return
	is_blocked = true
	position = (wall["position"] as Vector2) + (wall["normal"] as Vector2) * WALL_GAP
	stop()
