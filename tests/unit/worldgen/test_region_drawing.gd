extends GutTest
## Regions with a drawn ground plan, tested with Millrace: roads that bend, water, places along
## the roads, scenes between them, and what has happened to one part of the region.

const REGION: StringName = &"region.millrace"
const SCENES: Array[String] = ["location.worldgen.cabin", "location.worldgen.shop"]


func _def() -> RegionDef:
	return RegionDef.find(REGION)


## A copy of the region that a test may change.
func _changed(change: Callable) -> RegionDef:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_def().origin))
	change.call(data)
	var def: RegionDef = RegionDef.new()
	def.populate(data)
	return def


func _with_condition(rules: Dictionary) -> RegionDef:
	return _changed(
		func(data: Dictionary) -> void:
			data["drawn"]["conditions"] = [rules]
			data["drawn"]["scenes"] = {"pool": SCENES, "min": 2.0, "max": 2.0}
	)


func test_corners_are_rounded_and_ends_stay() -> void:
	var line: PackedVector2Array = [Vector2.ZERO, Vector2(10, 0), Vector2(10, 10)]
	var smooth: PackedVector2Array = RegionDrawing.smoothed(line)
	assert_eq(smooth[0], line[0])
	assert_eq(smooth[-1], line[-1])
	for index: int in range(1, smooth.size() - 1):
		var before: float = (smooth[index] - smooth[index - 1]).angle()
		var after: float = (smooth[index + 1] - smooth[index]).angle()
		assert_lt(absf(angle_difference(before, after)), deg_to_rad(50.0), "no sharp corner")


func test_steps_along_a_line_are_evenly_apart() -> void:
	var line: PackedVector2Array = [Vector2.ZERO, Vector2(5, 0), Vector2(5, 5)]
	var steps: Array[Dictionary] = RegionDrawing.steps_along(line, 3.0, 1.0)
	assert_eq(
		steps.map(func(step: Dictionary) -> Vector2: return step["at"]),
		[Vector2(1, 0), Vector2(4, 0), Vector2(5, 2)]
	)


func test_the_same_key_gives_the_same_ground_plan() -> void:
	var plan: RegionPlan = RegionGenerator.generate(_def(), 5)
	var again: RegionDrawing = RegionDrawing.of(_def(), plan.drawing.key)
	assert_eq(again.surface, plan.drawing.surface)
	assert_null(RegionDrawing.of(_def(), "nowhere//1"), "a plan that is gone")
	assert_null(RegionDrawing.of(_def(), plan.drawing.key + "1"), "a road too many")


func test_the_region_is_not_a_grid() -> void:
	# On a grid every road cell runs along one of two directions.
	var drawing: RegionDrawing = RegionGenerator.generate(_def(), 2).drawing
	var straight: int = 0
	var roads: int = 0
	for index: int in drawing.surface.size():
		if drawing.surface[index] == 2:
			roads += 1
			var off: float = fmod(drawing.heading_of[index] * RegionDrawing.HEADING_STEP, 90.0)
			straight += 1 if minf(off, 90.0 - off) < 3.0 else 0
	assert_gt(roads, 1000)
	assert_lt(float(straight) / roads, 0.6)


func test_places_stand_on_dry_land_beside_a_road() -> void:
	for run_seed: int in 12:
		var plan: RegionPlan = RegionGenerator.generate(_def(), run_seed)
		for place: RegionPlace in plan.places:
			if plan.drawing.spots.has(place.location_id):
				continue
			assert_true(plan.drawing.is_land(place.area()), place.location_id)
			if place.kind == RegionPlace.SCENE:
				# Those lie between the roads, and the generator only has to keep them dry.
				continue
			var near: Rect2i = place.area().grow(12)
			assert_false(plan.drawing.is_land(near), "%s has a road" % place.location_id)


func test_water_stops_walkers_but_not_the_streets() -> void:
	var plan: RegionPlan = RegionGenerator.generate(_def(), 1)
	var fill: RegionFill = RegionFill.new(plan, 1)
	var wet: int = 0
	for index: int in fill.cells.size():
		if fill.cells[index] == RegionFill.Cell.WATER:
			wet += 1
			assert_ne(plan.drawing.surface[index], 2)
	assert_gt(wet, 2000)
	assert_false(RegionFill.is_walkable_kind(RegionFill.Cell.WATER))


func test_a_plan_with_a_drawing_survives_saving() -> void:
	var rules: Dictionary = {"id": "flood", "radius_m": 60.0}
	var def: RegionDef = _with_condition(rules)
	var plan: RegionPlan = RegionGenerator.generate(def, 9)
	assert_eq(plan.condition["id"], &"flood")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(plan.to_dict()))
	var loaded: RegionPlan = RegionPlan.from_dict(def, saved)
	assert_eq_deep(loaded.to_dict(), plan.to_dict())
	var fill: RegionFill = RegionFill.new(plan, 9)
	var again: RegionFill = RegionFill.new(loaded, 9)
	assert_eq(again.cells, fill.cells)
	assert_eq(again.tiles, fill.tiles)
	saved["drawing"] = "gone//1"
	assert_null(RegionPlan.from_dict(def, saved), "its drawing no longer exists")


func test_a_condition_changes_one_part_away_from_the_start() -> void:
	var swap: Dictionary = {"tile.world.grass": "tile.buffer.scorched"}
	var def: RegionDef = _with_condition({"id": "fire", "radius_m": 60.0, "tiles": swap})
	for run_seed: int in 6:
		var plan: RegionPlan = RegionGenerator.generate(def, run_seed)
		var at: Vector2i = plan.condition["cell"]
		assert_gt(at.distance_to(plan.start_cell()), 60.0 + RegionGenerator.CALM_M)
		var fill: RegionFill = RegionFill.new(plan, run_seed)
		var burnt: int = fill.palette.find("tile.buffer.scorched")
		assert_gt(fill.tiles.count(burnt), 100, "seed %d" % run_seed)
		for index: int in fill.tiles.size():
			if fill.tiles[index] == burnt:
				var cell: Vector2i = Vector2i(
					index % fill.size.x, floori(index / float(fill.size.x))
				)
				assert_lt(cell.distance_to(at), 60.0 * 1.4)
				break


func test_scenes_keep_their_distance() -> void:
	var def: RegionDef = _with_condition({"id": "none", "radius_m": 60.0})
	for run_seed: int in 6:
		var plan: RegionPlan = RegionGenerator.generate(def, run_seed)
		var scenes: Array[RegionPlace] = plan.places.filter(
			func(place: RegionPlace) -> bool: return place.kind == RegionPlace.SCENE
		)
		assert_eq(scenes.size(), 2)
		for scene: RegionPlace in scenes:
			for other: RegionPlace in plan.places:
				if other != scene:
					var wide: Rect2i = scene.area().grow(RegionSiting.SCENE_GAP)
					assert_false(other.area().intersects(wide), other.location_id)


func test_the_land_reaches_into_the_rim_of_a_place_but_not_into_its_middle() -> void:
	var plan: RegionPlan = RegionGenerator.generate(RegionDef.find(&"region.millrace"), 4)
	var fill: RegionFill = RegionFill.new(plan, 4)
	var frayed: int = 0
	for place: RegionPlace in plan.places:
		if place.kind == RegionPlace.SCENE:
			continue
		var info: RegionPlaceInfo = place.info()
		var middle: Rect2i = place.area().grow(-ceili(RegionFill.FRAY_LEAST + RegionFill.FRAY_MOST))
		for y: int in info.size.y:
			for x: int in info.size.x:
				var code: int = info.ground[y * info.size.x + x]
				var cell: Vector2i = place.cell + Vector2i(x, y)
				var paint: int = fill.paint[cell.y * fill.size.x + cell.x]
				if code == RegionPlaceInfo.NO_GROUND:
					assert_eq(paint, RegionFill.NO_TILE, "nothing covers a floor")
					continue
				var tiles: MapTiles = MapTiles.of("millrace")
				var own: String = String(tiles.asset_id(info.ground_names[code]))
				if fill.paint_names[paint] != own:
					frayed += 1
					assert_false(middle.has_point(cell), "%s in %s" % [cell, place.location_id])
	assert_gt(frayed, 200)


## Millrace has grass of its own, which must count as grass here too.
func test_grass_in_a_scene_takes_on_the_ground_around_it() -> void:
	var def: RegionDef = _changed(
		func(data: Dictionary) -> void:
			for yard: Dictionary in data["yards"]:
				yard["tile"] = "tile.world.gravel"
	)
	var fill: RegionFill = RegionFill.new(RegionGenerator.generate(def, 1), 1)
	var seen: int = 0
	var green: int = 0
	for scene: RegionPlace in fill.plan.places.filter(
		func(place: RegionPlace) -> bool: return place.kind == RegionPlace.SCENE
	):
		var info: RegionPlaceInfo = scene.info()
		var grass: int = Array(info.ground_names).find(RegionFill.SCENE_GROUND)
		for index: int in info.ground.size():
			if info.ground[index] == grass:
				var row: int = scene.cell.y + floori(index / float(info.size.x))
				var cell: int = row * fill.size.x + scene.cell.x + index % info.size.x
				seen += 1
				green += 1 if fill.paint_names[fill.paint[cell]].ends_with(".grass") else 0
	assert_gt(seen, 100)
	assert_eq(green, 0, "no green patches where nothing grows")


func test_the_rim_of_a_place_never_turns_water_into_land_or_land_into_water() -> void:
	for region: String in ["millrace", "brennock", "stacks"]:
		var def: RegionDef = RegionDef.find(StringName("region." + region))
		var water: String = def.drawn["water"]["tile"]
		for run_seed: int in 3:
			var plan: RegionPlan = RegionGenerator.generate(def, run_seed)
			var fill: RegionFill = RegionFill.new(plan, run_seed)
			var wrong: int = 0
			for place: RegionPlace in plan.places:
				if place.kind != RegionPlace.SCENE:
					wrong += _count_wrong_water(fill, place, region, water)
			assert_eq(wrong, 0, "%s with seed %d" % [region, run_seed])


func _count_wrong_water(fill: RegionFill, place: RegionPlace, region: String, water: String) -> int:
	var info: RegionPlaceInfo = place.info()
	var wrong: int = 0
	for y: int in info.size.y:
		for x: int in info.size.x:
			var code: int = info.ground[y * info.size.x + x]
			if code == RegionPlaceInfo.NO_GROUND:
				continue
			var own: String = String(MapTiles.of(region).asset_id(info.ground_names[code]))
			var cell: Vector2i = place.cell + Vector2i(x, y)
			var shown: String = fill.paint_names[fill.paint[cell.y * fill.size.x + cell.x]]
			wrong += 1 if (own == water) != (shown == water) else 0
	return wrong
