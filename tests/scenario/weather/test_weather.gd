extends ScenarioTest
## Weather in a world: it reaches the rules, stays out of rooms, and lets a storm strike.

const SANDBOX: String = "weather/street"

var weather: WeatherSystem = null


func before_each() -> void:
	await open_sandbox(SANDBOX)
	weather = WeatherSystem.current(get_tree())


func after_each() -> void:
	Settings.reset_to_default(WeatherLightning.FLASHES)


func test_held_weather_reaches_the_rules() -> void:
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	assert_almost_eq(lighting.rain, 0.9, 0.01)
	Debug.execute("sky 0.5 0 0.4")
	await seconds(0.1)
	assert_almost_eq(lighting.fog, 0.5, 0.01)
	assert_almost_eq(lighting.rain, 0.0, 0.01)
	assert_almost_eq(weather.ash, 0.4, 0.01)


func test_the_ground_dries_slower_than_it_gets_wet() -> void:
	assert_almost_eq(weather.wetness, 1.0, 0.01)
	weather.hold(0.0, 0.0)
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	lighting.set_weather(0.0, 0.0)
	await seconds(2.0)
	assert_between(weather.wetness, 0.9, 0.999)


func test_rooms_stay_dry() -> void:
	var cover: WeatherCover = WeatherCover.new()
	var rooms: Array[Node] = get_tree().get_nodes_in_group(InteriorShade.GROUP)
	assert_gt(rooms.size(), 0)
	for node: Node in rooms:
		var room: InteriorShade = node as InteriorShade
		cover.follow(get_tree(), room.global_position, room.level)
		assert_true(cover.is_covered(room.global_position), "middle of a room")
		var beside: Vector2 = Vector2(room.size.x / 2.0 + Units.m(40.0), 0.0)
		assert_false(cover.is_covered(room.global_position + beside), "far from it")


func test_a_storm_strikes_and_the_flash_can_be_turned_off() -> void:
	weather.hold(0.0, 1.0)
	weather.settle()
	await seconds(0.1)
	assert_almost_eq(weather.storm(), 1.0, 0.01)
	weather.lightning.strike()
	await seconds(0.16)
	assert_true(weather.lightning.enabled)
	Settings.set_value(WeatherLightning.FLASHES, 0.0)
	weather.lightning.strike()
	await seconds(0.16)
	assert_false(weather.lightning.enabled)


func test_nothing_falls_below_the_ground() -> void:
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	weather.draw_now(lighting)
	assert_true((weather.get_child(0) as CanvasItem).visible)
	lighting.view_level = Layers.Level.BELOW
	weather.draw_now(lighting)
	assert_false((weather.get_child(0) as CanvasItem).visible)
	assert_false((weather.get_child(1) as CanvasItem).visible)
