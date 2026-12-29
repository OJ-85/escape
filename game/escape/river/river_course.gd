class_name RiverCourse
extends Node
## The water of one trip: its maps laid end to end, their gates in order, and the patrol craft.
## Lies far away from every region and only exists while somebody is on it.

const FOLDER: String = "res://content/routes/river/%s.tscn"
const STREET: Layers.Level = Layers.Level.STREET
const PATROL: StringName = &"enemy.river_patrol"

var maps: Array[MapLocation] = []
var gates: Array[MapMarker] = []
var craft: Array[RiverPatrol] = []
var flotsam: Array[Flotsam] = []
## The map on which nobody puts out, because somebody paid for it. Null if there is none.
var asleep: MapLocation = null

var _lines: Array[MapMarker] = []
var _buoys: Array[RiverBuoy] = []
var _next_gate: int = 0
var _random: RandomNumberGenerator = null


## Puts the maps into the world. `parent` holds the other locations of the world.
func build(parent: Node, names: Array, at: Vector2) -> void:
	for map_name: String in names:
		var map: MapLocation = (load(FOLDER % map_name) as PackedScene).instantiate() as MapLocation
		parent.add_child(map)
		map.global_position = at
		at.x += Units.m(map.size_cells.x)
		maps.append(map)
		var here: Array[MapMarker] = map.markers(&"river_gate")
		here.sort_custom(
			func(a: MapMarker, b: MapMarker) -> bool: return a.text("step") < b.text("step")
		)
		gates.append_array(here)
		_lines.append_array(map.markers(&"river_line"))
	for gate: MapMarker in gates:
		if gate.props.has("radius_m"):
			_add_buoy(gate)


func _add_buoy(gate: MapMarker) -> void:
	var buoy: RiverBuoy = RiverBuoy.new()
	buoy.is_next = _buoys.is_empty()
	buoy.z_as_relative = false
	buoy.z_index = Layers.z_for(STREET)
	gate.location.add_child(buoy)
	buoy.global_position = gate.global_position()
	_buoys.append(buoy)


func start() -> Vector2:
	return maps[0].markers(&"river_start")[0].global_position()


func bounds() -> Rect2:
	var result: Rect2 = maps[0].bounds()
	for map: MapLocation in maps:
		result = result.merge(map.bounds())
	return result


## The craft of the river come out. With the lights dark, the Authority sends more of them.
func launch(is_blackout: bool, night: StringName) -> void:
	_random = Rng.fixed(&"river.night", night)
	for map: MapLocation in _awake():
		for marker: MapMarker in map.markers(&"river_patrol"):
			if marker.text("when", "any") == "any" or is_blackout:
				craft.append(_launch_one(map, marker))


func _awake() -> Array[MapLocation]:
	return maps.filter(func(map: MapLocation) -> bool: return map != asleep)


func _launch_one(map: MapLocation, marker: MapMarker) -> RiverPatrol:
	var stops: Array[MapMarker] = map.markers(&"river_stop").filter(
		func(stop: MapMarker) -> bool: return stop.text("craft") == marker.text("craft")
	)
	stops.sort_custom(
		func(a: MapMarker, b: MapMarker) -> bool: return a.text("step") < b.text("step")
	)
	var way: PackedVector2Array = [marker.global_position()]
	for stop: MapMarker in stops:
		way.append(stop.global_position())
	# Nobody can learn by heart where they are at the start of the night.
	var first: int = _random.randi_range(0, way.size() - 1)
	return _put_out(marker.text("craft"), way.slice(first) + way.slice(0, first))


## A craft at the first of these places, which goes round all of them.
func _put_out(craft_name: StringName, way: PackedVector2Array) -> RiverPatrol:
	var id: StringName = StringName("river.patrol.%s" % craft_name)
	var system: HumanSystem = HumanSystem.current(get_tree())
	var unit: RiverPatrol = system.spawn(PATROL, way[0], STREET, id) as RiverPatrol
	# A trip starts from its beginning after loading, so nothing of its craft is ever saved.
	unit.saveable.save_id = &""
	unit.saveable.remove_from_group(Groups.SAVEABLE)
	unit.set_course(way)
	return unit


## Puts drifting things on open water, other ones every night. The physics of the maps must have
## run once, or it does not know yet where the banks are.
func strew(count: int, numbers: Dictionary) -> void:
	var things: Array = numbers["things"]
	var place: Rect2 = bounds()
	var apart: float = Units.m(numbers["clear_m"] as float)
	for _try: int in count * 12:
		if flotsam.size() >= count:
			return
		var at: Vector2 = Vector2(
			_random.randf_range(place.position.x, place.end.x),
			_random.randf_range(place.position.y, place.end.y)
		)
		var thing: Dictionary = things[_random.randi_range(0, things.size() - 1)]
		var spin: float = _random.randf_range(-0.12, 0.12)
		var turn: float = _random.randf_range(0.0, TAU)
		if at.distance_to(start()) < Units.m(numbers["start_m"] as float) or _is_kept_free(at):
			continue
		if flotsam.any(func(o: Flotsam) -> bool: return o.global_position.distance_to(at) < apart):
			continue
		var radius_m: float = thing["radius_m"]
		if not _is_open_water(at, radius_m + 0.6):
			continue
		var new: Flotsam = Flotsam.create(StringName(thing["sprite"] as String), radius_m, spin)
		new.rotation = turn
		WorldRoot.current(get_tree()).spawn(new, at, STREET)
		flotsam.append(new)


func _is_kept_free(at: Vector2) -> bool:
	for map: MapLocation in maps:
		for marker: MapMarker in map.markers(&"river_clear"):
			var radius: float = Units.m(marker.props["radius_m"] as float)
			if at.distance_to(marker.global_position()) < radius:
				return true
	return false


func _is_open_water(at: Vector2, radius_m: float) -> bool:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(radius_m)
	query.shape = circle
	query.transform = Transform2D(0.0, at)
	query.collision_mask = Layers.mask([Layers.Category.SOLID, Layers.Category.LOW], STREET)
	return maps[0].get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## The shore tells every craft within reach where the boat is.
func call_craft(at: Vector2, way: Vector2, reach_m: float) -> void:
	for unit: RiverPatrol in craft:
		if unit.global_position.distance_to(at) <= Units.m(reach_m):
			unit.summon(at, way)


## One more craft puts out ahead of the boat, from the nearest place on a round that lies at
## least this far down the river. Returns null near the end, where there is none.
func launch_ahead(at: Vector2, ahead_m: float) -> RiverPatrol:
	var best: Vector2 = Vector2.INF
	for map: MapLocation in _awake():
		for stop: MapMarker in map.markers(&"river_stop"):
			var place: Vector2 = stop.global_position()
			if place.x - at.x >= Units.m(ahead_m) and place.x < best.x:
				best = place
	if not best.is_finite():
		return null
	var way: PackedVector2Array = [best, at]
	var unit: RiverPatrol = _put_out(StringName("called_%d" % craft.size()), way)
	craft.append(unit)
	return unit


## Everybody with a gun or a lamp on this water. Out here nobody asks who is coming.
func guards() -> Array[HumanUnit]:
	var place: Rect2 = bounds()
	var result: Array[HumanUnit] = []
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		var unit: HumanUnit = node as HumanUnit
		if not unit.is_queued_for_deletion() and place.has_point(unit.global_position):
			result.append(unit)
	return result


func next_gate() -> MapMarker:
	return gates[_next_gate] if _next_gate < gates.size() else null


func gates_left() -> int:
	return gates.size() - _next_gate


## Notes the gates that the boat has passed. Returns true when it was the last.
func pass_gates(at: Vector2) -> bool:
	var gate: MapMarker = next_gate()
	if gate != null and _is_through(gate, at):
		_next_gate += 1
		for index: int in _buoys.size():
			_buoys[index].is_next = index == _next_gate
		Services.audio.play_ui(&"sfx.boat.gate")
	return next_gate() == null


## A gate is a line across the river, or a buoy when it has a radius.
func _is_through(gate: MapMarker, at: Vector2) -> bool:
	var place: Vector2 = gate.global_position()
	var radius: float = gate.props.get("radius_m", 0.0)
	return at.x >= place.x if radius <= 0.0 else at.distance_to(place) <= Units.m(radius)


## The line somebody aboard says here, once, or empty. Whoever rushes past two hears the second.
func line_at(at: Vector2) -> StringName:
	var line: StringName = &""
	for marker: MapMarker in _lines.duplicate():
		if at.x >= marker.global_position().x:
			_lines.erase(marker)
			line = StringName(marker.text("text"))
	return line


func clear() -> void:
	for unit: HumanUnit in guards():
		unit.queue_free()
	for thing: Flotsam in flotsam:
		if is_instance_valid(thing):
			thing.queue_free()
	for map: MapLocation in maps:
		map.queue_free()
	queue_free()
