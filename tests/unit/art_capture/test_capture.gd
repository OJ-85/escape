extends GutTest

const Survey = preload("res://tools/art/capture/capture.gd")
const Sheets = preload("res://tools/art/capture/sheets.gd")


func test_the_black_point_is_exclusive() -> void:
	var result: Dictionary = Survey.measure(PackedByteArray([15, 15, 15, 16, 16, 16]))
	assert_eq(result["brightness"], 15.5)
	assert_eq(result["black"], 0.5)


func test_luma_weights_every_channel_and_pixel() -> void:
	var result: Dictionary = Survey.measure(PackedByteArray([255, 0, 0, 0, 255, 0, 0, 0, 255]))
	assert_eq(result["brightness"], 85.0)
	assert_eq(result["black"], 0.0)
	var red: Dictionary = Survey.measure(PackedByteArray([100, 0, 0]))
	assert_eq(red["brightness"], 29.9)


func test_each_region_has_five_landmarks_with_the_player_inside() -> void:
	assert_eq(Survey.HOURS.size(), 3)
	for id: StringName in Content.registry(&"regions").ids():
		if String(id).begins_with("region.sandbox."):
			continue
		var region: String = String(id).trim_prefix("region.")
		assert_has(Survey.PLACES, region)
		var places: Dictionary = Survey.PLACES[region]
		assert_eq(places.size(), 5)
		for landmark: String in places:
			var key: StringName = StringName("location.%s.%s" % [region, landmark])
			var place: RegionPlaceInfo = RegionPlaceInfo.of(key)
			assert_true(Rect2i(Vector2i.ZERO, place.size).has_point(places[landmark]), key)
			assert_true(place.is_open(places[landmark]), String(key))


func test_prop_pages_cover_every_world_sprite_once() -> void:
	var sheets: Sheets = autofree(Sheets.new())
	var ids: Array = []
	for group: Array in sheets.props().values():
		ids.append_array(group)
	for id: StringName in Assets.ids("sprite.world."):
		assert_eq(ids.count(String(id)), 1, String(id))
