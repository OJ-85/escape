extends GutTest
## The compiled data of a location, before any chunk is built.

var _location: MapLocation = null


func before_each() -> void:
	var scene: PackedScene = load("res://content/locations/_sandbox/pump_house.tscn")
	_location = scene.instantiate() as MapLocation
	_location.position = Vector2(320, 640)
	add_child_autofree(_location)


func test_header_is_compiled() -> void:
	assert_eq(_location.location_id, &"location.sandbox.pump_house")
	assert_eq(_location.region(), "sandbox")
	assert_eq(_location.size_cells, Vector2i(20, 14))
	assert_eq(_location.bounds(), Rect2(320, 640, 640, 448))


func test_cells_and_positions_match() -> void:
	assert_eq(_location.cell_to_world(Vector2i(1, 0)), Vector2(320 + 48, 640 + 16))
	assert_eq(_location.world_to_cell(_location.cell_to_world(Vector2i(7, 5))), Vector2i(7, 5))


func test_markers_have_stable_ids_and_props() -> void:
	var valves: Array[MapMarker] = _location.markers(&"marker")
	assert_eq(valves.size(), 1)
	assert_eq(valves[0].text("id"), "pump_valve")
	assert_eq(valves[0].save_id, &"sandbox.pump_house.below.18_4")
	assert_eq(valves[0].level, Layers.Level.BELOW)
	assert_eq(_location.markers(&"exit").size(), 2)
