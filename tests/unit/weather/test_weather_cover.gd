extends GutTest
## Where puddles may stand.


func _chunk(tiles: PackedStringArray, ground: PackedStringArray) -> MapChunk:
	var part: MapPart = MapPart.new()
	part.palette = tiles
	part.ground = ground
	var place: MapLocation = autofree(MapLocation.new()) as MapLocation
	place.location_id = &"location.millrace.test"
	return autofree(MapChunk.new(place, part)) as MapChunk


func test_no_puddle_stands_on_gravel() -> void:
	var tiles: PackedStringArray = ["tile.world.asphalt", "tile.world.gravel"]
	var drains: Image = WeatherCover.new()._drains_of(_chunk(tiles, ["01", ".1"]))
	assert_eq(drains.get_pixel(0, 0).g, 0.0, "asphalt")
	assert_eq(drains.get_pixel(1, 0).g, 1.0, "gravel")
	assert_eq(drains.get_pixel(0, 1).g, 0.0, "nothing at all")
	assert_eq(drains.get_pixel(1, 1).r, 0.0, "gravel is not a roof")


func test_a_street_needs_no_picture() -> void:
	assert_null(WeatherCover.new()._drains_of(_chunk(["tile.world.asphalt"], ["00"])))


func test_every_ground_named_is_drawn_somewhere() -> void:
	var tiles: Array = Assets.ids("tile.").map(
		func(id: StringName) -> String: return String(id).get_slice(".", 2)
	)
	for tile: String in Content.tuning(&"weather").table("puddles")["none_on"]:
		assert_has(tiles, tile)


func test_water_has_flow_but_gravel_and_the_bridge_have_none() -> void:
	var names: PackedStringArray = [
		"tile.millrace.water", "tile.world.gravel", "tile.world.asphalt"
	]
	var picture := WeatherCover.new()._drains_of(_chunk(names, ["010", "222", "0.0"]))
	assert_almost_eq(picture.get_pixel(0, 0).b, .25, .005)
	assert_eq(picture.get_pixel(0, 0).g, 1.0, "the river cannot collect puddles")
	assert_eq(picture.get_pixel(1, 0).b, 0.0, "no current on gravel")
	assert_eq(picture.get_pixel(2, 1).b, 0.0, "dry crossing")
	assert_eq(picture.get_pixel(1, 2).b, 0.0, "missing tile")


func test_current_follows_the_nearest_reach_including_flipped_plans() -> void:
	var paths: Array[Dictionary] = [
		{"at": PackedVector2Array([Vector2(12, 1), Vector2(12, 1), Vector2(12, 32)])},
		{"at": PackedVector2Array([Vector2(1, 17), Vector2(28, 17)])}
	]
	assert_eq(WeatherCover.flow_near(Vector2(15, 4), paths), 0.25)
	assert_eq(WeatherCover.flow_near(Vector2(25, 18), paths), 0.75)
	for entry: Dictionary in paths:
		var line: PackedVector2Array = entry["at"]
		line.reverse()
		entry["at"] = line
	assert_eq(WeatherCover.flow_near(Vector2(15, 4), paths), 0.5)
	assert_eq(WeatherCover.flow_near(Vector2(25, 18), paths), 1.0)


func test_eaves_send_the_drip_past_the_wall_but_leave_the_sky_open() -> void:
	var chunk := _chunk(["tile.world.asphalt", "wall"], ["000"])
	chunk.part.top = [".1."]
	var picture := WeatherCover.new()._drains_of(chunk)
	assert_between(picture.get_pixel(1, 0).r, 0.25, 0.49)
	assert_eq(picture.get_pixel(1, 0).g, 1.0)
	assert_eq(picture.get_pixel(2, 0).r, 0.0)
