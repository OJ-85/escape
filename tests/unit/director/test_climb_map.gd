extends GutTest
## Climbing routes on the compiled town block.

const STREET: Layers.Level = Layers.Level.STREET
const ROOF: Layers.Level = Layers.Level.ROOF

var _place: MapLocation = null
var _climbs: NightjarClimbMap = null


func before_all() -> void:
	var scene: PackedScene = load("res://content/locations/_sandbox/town_block.tscn")
	_place = scene.instantiate() as MapLocation
	add_child(_place)
	var start: int = Time.get_ticks_usec()
	_climbs = NightjarClimbMap.of(_place)
	gut.p("Built in %.1f ms" % ((Time.get_ticks_usec() - start) / 1000.0))


func after_all() -> void:
	_place.free()


func _cell(x: int, y: int) -> Vector2:
	return _place.cell_to_world(Vector2i(x, y))


func test_streets_and_roofs_are_different_areas() -> void:
	assert_eq(_climbs.area_at(_cell(1, 20), STREET), _climbs.outdoors)
	assert_eq(_climbs.area_at(_cell(40, 41), STREET), _climbs.outdoors)
	assert_ne(_climbs.area_at(_cell(5, 8), ROOF), _climbs.area_at(_cell(25, 8), ROOF))


func test_from_the_street_it_climbs_the_nearest_wall() -> void:
	var link: NightjarClimbMap.Link = _climbs.next_link(_cell(8, 20), STREET, _cell(8, 8), ROOF)
	assert_eq(link.to_level, ROOF)
	assert_lt(_cell(8, 20).distance_to(_place.cell_to_world(link.from)), Units.m(6.0))


func test_from_roof_to_roof_it_leaps() -> void:
	var link: NightjarClimbMap.Link = _climbs.next_link(_cell(5, 8), ROOF, _cell(25, 8), ROOF)
	assert_eq(link.from_level, ROOF)
	assert_eq(link.to_level, ROOF)
	assert_eq(link.to_area, _climbs.area_at(_cell(25, 8), ROOF))


func test_walking_needs_no_link() -> void:
	assert_null(_climbs.next_link(_cell(1, 20), STREET, _cell(60, 20), STREET))


func test_a_place_inside_a_wall_settles_beside_it() -> void:
	var at: Vector2 = _climbs.settle(_cell(2, 5), STREET)
	assert_true(_climbs.grid.is_open(_place.world_to_cell(at), STREET))
	assert_eq(_climbs.settle(_cell(1, 20), STREET), _cell(1, 20))
