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
