extends GutTest
## A dense town on a drawn ground plan: places stand on building lots, their roofs are joined
## though there is no grid, and scenes stay out from under the catwalks.

const LOTS: Array = [[20.0, 20.0], [54.0, 24.0], [22.0, 60.0], [58.0, 62.0]]
const BLOCKS: Array[String] = ["block_a", "block_b", "block_c"]

var _plan: RegionPlan = null
var _siting: RegionSiting = null


func before_each() -> void:
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://content/regions/_sandbox/roofs.json")
	)
	data["drawn"] = {
		"plans": ["none"],
		"roads": {"street": {"width": 5.0, "tile": "tile.world.asphalt"}},
		"edge": "",
	}
	var def: RegionDef = RegionDef.new()
	def.populate(data)
	var drawn: Dictionary = {
		"roads": [{"kind": "street", "at": [[-20.0, 41.0], [120.0, 41.0]]}], "lots": LOTS
	}
	_plan = RegionPlan.new()
	_plan.def = def
	_plan.drawing = RegionDrawing.new(def, drawn, "none//1", "", "1")
	var always: Callable = func(_id: StringName, _blocks: Rect2i, _zone: String) -> bool:
		return true
	_siting = RegionSiting.new(_plan, RegionGenerator.random_for(3, "test"), always)


func _stand(id: StringName, area: Rect2i) -> void:
	var place: RegionPlace = RegionPlace.new()
	place.location_id = id
	place.cell = area.position
	place.size = area.size
	place.blocks = _plan.def.blocks_under(area)
	_plan.places.append(place)


func _fill_lots() -> void:
	for block: String in BLOCKS:
		var info: RegionPlaceInfo = RegionPlaceInfo.of(StringName("location.worldgen." + block))
		_stand(info.id, _siting.find(info, "any"))


func test_places_stand_on_lots_of_their_own() -> void:
	_fill_lots()
	var taken: Dictionary[Vector2i, bool] = {}
	for place: RegionPlace in _plan.places:
		assert_true(place.area().has_area(), "%s found a lot" % place.location_id)
		var middle: Vector2i = place.area().get_center() - Vector2i.ONE * RegionDef.MARGIN
		for lot: Array in LOTS:
			var at: Vector2 = Vector2(lot[0] as float, lot[1] as float)
			if at.distance_to(middle) < 2.0:
				taken[Vector2i(at)] = true
	assert_eq(taken.size(), BLOCKS.size())


func test_roofs_are_joined_without_a_grid() -> void:
	_fill_lots()
	assert_eq(RegionRoofways.cut_off(_plan), [] as Array[StringName])
	assert_gt(RegionRoofways.new(_plan, 5).links.size(), 1)
	_plan.places[0].cell += Vector2i(400, 0)
	assert_eq(RegionRoofways.cut_off(_plan).size(), 2, "too far for a catwalk")


func test_no_catwalk_runs_over_a_third_place() -> void:
	_fill_lots()
	for ways: Rect2i in RegionRoofways.corridors(_plan):
		var touched: int = 0
		for place: RegionPlace in _plan.places:
			touched += 1 if place.area().intersects(ways) else 0
		assert_lte(touched, 2)


func test_scenes_keep_clear_of_the_catwalks() -> void:
	_fill_lots()
	var ways: Array[Rect2i] = RegionRoofways.corridors(_plan)
	_siting.keep_free(ways)
	var info: RegionPlaceInfo = RegionPlaceInfo.of(&"location.worldgen.cabin")
	var found: int = 0
	for _round: int in 40:
		var area: Rect2i = _siting.find_scene(info)
		found += 1 if area.has_area() else 0
		for way: Rect2i in ways:
			assert_false(area.has_area() and way.intersects(area))
	assert_gt(found, 0)
