class_name NightEntry
extends RefCounted
## Finds places from which infected can enter: out of the player's sight, preferably dark or
## at an exit of the map, and with a way to the player that no distant door bars.

const NOWHERE: Vector2 = Vector2.INF
const STREET: Layers.Level = Layers.Level.STREET

var _host: Node2D = null
var _tuning: TuningTable = Content.tuning(&"director")


## `host` is any node in the world, for its physics and navigation.
func _init(host: Node2D) -> void:
	_host = host


## The best of a handful of places around a point, or NOWHERE.
func find(around: Vector2, random: RandomNumberGenerator) -> Vector2:
	var best: Vector2 = NOWHERE
	var best_score: float = -INF
	var shades: Array[Node] = _host.get_tree().get_nodes_in_group(InteriorShade.GROUP)
	var exits: Array[Vector2] = _exits(around)
	var barriers: Array[Vector2] = _barriers(around)
	var samples: int = _tuning.integer("spawn.samples")
	var nearest: float = _tuning.number("spawn.minimum_m")
	var furthest: float = _tuning.number("spawn.maximum_m")
	var turn: float = random.randf() * TAU
	for index: int in samples + exits.size():
		var is_exit: bool = index < exits.size()
		var wanted: Vector2 = NOWHERE
		if is_exit:
			wanted = exits[index]
		else:
			var distance: float = Units.m(random.randf_range(nearest, furthest))
			wanted = around + Vector2.from_angle(turn + index * TAU / samples) * distance
		var at: Vector2 = _reachable(around, wanted, barriers)
		if at == NOWHERE or not is_hidden(at) or _is_indoors(at, shades):
			continue
		var score: float = random.randf() * 0.3
		score += _tuning.number("spawn.exit_bonus") if is_exit else 0.0
		score -= _exposure(at) * _tuning.number("spawn.light_penalty")
		var away: float = Units.to_metres(at.distance_to(around)) / furthest
		score -= away * _tuning.number("spawn.distance_penalty")
		if score > best_score:
			best = at
			best_score = score
	return best


## Whether something could appear here without the player seeing it.
func is_hidden(at: Vector2) -> bool:
	var player: Node2D = _host.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		return true
	var distance: float = at.distance_to(player.global_position)
	if distance < Units.m(_tuning.number("spawn.minimum_m")):
		return false
	if distance >= Units.m(_tuning.number("spawn.in_view_m")):
		return true
	# From a roof the walls of the street hide nothing, but there darkness and distance do.
	var senses: SensesSystem = SensesSystem.current(_host.get_tree())
	if senses == null:
		return true
	return not senses.field.sees(_host, at, STREET, senses.light_at(at, STREET).x)


## The end of the way towards a point, when that is near enough to the point.
func _reachable(from: Vector2, wanted: Vector2, barriers: Array[Vector2]) -> Vector2:
	var path: PackedVector2Array = way(from, wanted)
	if path.is_empty() or path[-1].distance_to(wanted) > Units.m(2.0):
		return NOWHERE
	for barrier: Vector2 in barriers:
		for index: int in path.size() - 1:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(
				barrier, path[index], path[index + 1]
			)
			if near.distance_to(barrier) < Units.PER_METRE / 2.0:
				return NOWHERE
	return path[-1]


## Closed doors that would keep infected from ever getting near. The doors around the player
## and those of the home the player is in do not count, because a siege is about those.
func _barriers(around: Vector2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var home: Node2D = NightSiege.home_at(_host.get_tree(), around)
	for node: Node in _host.get_tree().get_nodes_in_group(Groups.ENTITY):
		var door: MapDoor = node as MapDoor
		if door == null or door.is_open or door.is_broken or not door.is_inside_tree():
			continue
		if home != null and NightSiege.is_part_of(home, door.global_position):
			continue
		if door.global_position.distance_to(around) > Units.m(_tuning.number("home.radius_m")):
			result.append(door.global_position)
	return result


func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	return NavigationServer2D.map_get_path(
		_host.get_world_2d().navigation_map,
		from,
		to,
		true,
		Layers.nav_bit(Layers.NavKind.WALK, STREET)
	)


## Exits of the maps within the reach of a spawn.
func _exits(around: Vector2) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for node: Node in _host.get_tree().get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(&"exit"):
			var at: Vector2 = marker.global_position()
			var distance: float = Units.to_metres(at.distance_to(around))
			if (
				distance >= _tuning.number("spawn.minimum_m")
				and distance <= _tuning.number("spawn.maximum_m")
			):
				result.append(at)
	return result


func _is_indoors(at: Vector2, shades: Array[Node]) -> bool:
	for node: Node in shades:
		var shade: InteriorShade = node as InteriorShade
		if shade.level == STREET and shade.covers(at):
			return true
	return false


func _exposure(at: Vector2) -> float:
	var senses: SensesSystem = SensesSystem.current(_host.get_tree())
	return senses.light_at(at, STREET).x if senses != null else 0.0
