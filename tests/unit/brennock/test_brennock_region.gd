extends GutTest
## The rules of Brennock: every run can be played, on the street and on the roofs.

const SEEDS: int = 200
const REGION: StringName = &"region.brennock"
const PLACE: String = "location.brennock.%s"
## The one place without a roof to stand on.
const SQUARE: String = "garnet_square"


func _def() -> RegionDef:
	return RegionDef.find(REGION)


func _info(place: String) -> RegionPlaceInfo:
	return RegionPlaceInfo.of(StringName(PLACE % place))


func _names(entries: Array) -> Array[String]:
	var result: Array[String] = []
	for entry: Variant in entries:
		var id: String = entry if entry is String else (entry as Dictionary)["location"]
		var place: String = id.get_slice(".", 2)
		if not result.has(place):
			result.append(place)
	return result


func _all_places() -> Array[String]:
	var def: RegionDef = _def()
	return _names(def.landmarks + def.crossings + (def.sites["pool"] as Array))


func test_every_seed_can_be_played() -> void:
	var layouts: Dictionary[String, bool] = {}
	for run_seed: int in SEEDS:
		var plan: RegionPlan = RegionGenerator.generate(_def(), run_seed)
		var fill: RegionFill = RegionFill.new(plan, run_seed)
		assert_eq(RegionCheck.layout_problems(plan), PackedStringArray(), "seed %d" % run_seed)
		assert_eq(RegionCheck.reach_problems(fill), PackedStringArray(), "seed %d" % run_seed)
		layouts[JSON.stringify(plan.to_dict())] = true
	assert_eq(layouts.size(), SEEDS, "every run has its own layout")


func test_the_landmarks_are_there_in_every_run() -> void:
	var needed: Array[String] = _names(_def().landmarks + _def().crossings)
	assert_eq(needed.size(), 11)
	for run_seed: int in 20:
		var plan: RegionPlan = RegionGenerator.generate(_def(), run_seed)
		for place: String in needed:
			assert_not_null(plan.place(StringName(PLACE % place)), place)


func test_it_has_the_content_the_plan_asks_for() -> void:
	var counts: Dictionary[StringName, int] = {}
	for place: String in _all_places():
		for type: StringName in [&"hideout", &"den", &"start", &"crossing", &"roost"]:
			counts[type] = counts.get(type, 0) + _info(place).markers(type).size()
	assert_eq(_all_places().size(), 25)
	assert_eq(
		counts, {&"hideout": 2, &"den": 3, &"start": 1, &"crossing": 2, &"roost": 1} as Dictionary
	)


func test_a_hideout_has_everything_a_home_needs() -> void:
	for place: String in ["cannery_loft", "print_works"]:
		for type: String in ["rest", "generator", "stash", "workbench", "stove", "escape_board"]:
			assert_eq(_info(place).markers(StringName(type)).size(), 1, "%s in %s" % [type, place])


func test_every_building_joins_the_rooftop_network() -> void:
	for place: String in _all_places():
		var ports: int = _info(place).markers(&"roof_port").size()
		if place == SQUARE:
			assert_eq(ports, 0, place)
		else:
			assert_gt(ports, 1, "%s can be entered and left by its roof" % place)


## All levels share one navigation map, where at most two edges may lie in one place.
func test_catwalks_never_share_an_edge_with_the_street() -> void:
	for run_seed: int in range(1, 11):
		var fill: RegionFill = RegionFill.new(RegionGenerator.generate(_def(), run_seed), run_seed)
		var ground: MapLocation = RegionGround.build(fill)
		var most: int = 0
		var uses: Dictionary[Vector4i, int] = {}
		for part: MapPart in ground.parts:
			for edge: Vector4i in _edges(part):
				uses[edge] = uses.get(edge, 0) + 1
				most = maxi(most, uses[edge])
		assert_eq(most, 2, "seed %d" % run_seed)
		ground.free()


func _edges(part: MapPart) -> Array[Vector4i]:
	var result: Array[Vector4i] = []
	var corner: Vector2i = part.chunk * MapPart.CELLS * int(Units.PER_METRE)
	for polygon: PackedInt32Array in part.walk_polygons:
		for index: int in polygon.size():
			var a: Vector2i = Vector2i(part.walk_points[polygon[index]]) + corner
			var b: Vector2i = Vector2i(part.walk_points[polygon[index - 1]]) + corner
			var from: Vector2i = a if a < b else b
			var to: Vector2i = b if a < b else a
			result.append(Vector4i(from.x, from.y, to.x, to.y))
	return result
