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

var _lines: Array[MapMarker] = []
var _buoys: Array[RiverBuoy] = []
var _next_gate: int = 0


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
func launch(is_blackout: bool) -> void:
	for map: MapLocation in maps:
		for marker: MapMarker in map.markers(&"river_patrol"):
			if marker.text("when", "any") == "any" or is_blackout:
				craft.append(_launch_one(map, marker))


func _launch_one(map: MapLocation, marker: MapMarker) -> RiverPatrol:
	var id: StringName = StringName("river.patrol.%s" % marker.text("craft"))
	var system: HumanSystem = HumanSystem.current(get_tree())
	var unit: RiverPatrol = (
		system.spawn(PATROL, marker.global_position(), STREET, id) as RiverPatrol
	)
	# A trip starts from its beginning after loading, so nothing of its craft is ever saved.
	unit.saveable.save_id = &""
	unit.saveable.remove_from_group(Groups.SAVEABLE)
	var stops: Array[MapMarker] = map.markers(&"river_stop").filter(
		func(stop: MapMarker) -> bool: return stop.text("craft") == marker.text("craft")
	)
	stops.sort_custom(
		func(a: MapMarker, b: MapMarker) -> bool: return a.text("step") < b.text("step")
	)
	var way: PackedVector2Array = [marker.global_position()]
	for stop: MapMarker in stops:
		way.append(stop.global_position())
	unit.set_course(way)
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
	for map: MapLocation in maps:
		map.queue_free()
	queue_free()
