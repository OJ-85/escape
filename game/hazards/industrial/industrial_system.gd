class_name IndustrialSystem
extends Node
## One per world. Keeps the valves and the wiring of every location, whether it is loaded or not.

const GROUP: StringName = &"industrial_system"
const SECTION: StringName = &"industrial"

var _plants: Dictionary[StringName, IndustrialPlant] = {}


static func current(tree: SceneTree) -> IndustrialSystem:
	return tree.get_first_node_in_group(GROUP) as IndustrialSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)


## The plant of a location, as its map describes it until somebody touches it.
func plant_of(location: MapLocation) -> IndustrialPlant:
	var plant: IndustrialPlant = plant_with_id(location.location_id)
	for marker: MapMarker in location.markers(&"gas_valve"):
		plant.declare_valve(StringName(marker.text("line")), marker.text("open") == "yes")
	for marker: MapMarker in location.markers(&"power_switch"):
		plant.declare_circuit(StringName(marker.text("circuit")), marker.text("on") == "yes")
	return plant


func plant_with_id(location_id: StringName) -> IndustrialPlant:
	if not _plants.has(location_id):
		var capacity: float = Content.tuning(&"industrial").number("power.capacity")
		_plants[location_id] = IndustrialPlant.new(roundi(capacity))
	return _plants[location_id]


func save_state() -> Dictionary:
	var data: Dictionary = {}
	for id: StringName in _plants:
		data[String(id)] = _plants[id].save_state()
	return data


## Things on the map hold on to their plant, so it is changed and not replaced.
func load_state(data: Dictionary) -> void:
	for id: StringName in _plants:
		_plants[id].load_state({"valves": {}, "circuits": {}})
	for id: String in data:
		plant_with_id(StringName(id)).load_state(data[id] as Dictionary)
