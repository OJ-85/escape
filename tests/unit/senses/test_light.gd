extends GutTest
## Light: its shape, the day, what a place receives, and the shadow budget.

var _world: WorldRoot = null
var _senses: SensesSystem = null
var _lighting: LightingSystem = null


func before_each() -> void:
	GameClock.reset()
	GameClock.running = false
	GameClock.set_time(1, 0.0)
	_world = WorldRoot.new()
	add_child_autofree(_world)
	_senses = SensesSystem.current(get_tree())
	_lighting = LightingSystem.current(get_tree())


func after_each() -> void:
	GameClock.reset()


func _lamp(at: Vector2, uv: float = 0.0) -> WorldLight:
	var light: WorldLight = WorldLight.new()
	light.position = at
	light.radius_m = 5.0
	light.uv = uv
	_world.add_child(light)
	return light


func _wall(at: Vector2) -> void:
	var scene: PackedScene = load("res://game/core/sandbox/wall.tscn")
	_world.spawn(scene.instantiate() as Node2D, at, Layers.Level.STREET)


func _exposure(at: Vector2, level: Layers.Level = Layers.Level.STREET) -> float:
	return _senses.light_at(at, level).x


func _night() -> float:
	return AmbientLight.sky_exposure(GameClock.phase(), GameClock.phase_progress())


func test_light_fades_to_nothing_at_its_radius() -> void:
	assert_almost_eq(LightShape.strength(Vector2.ZERO, PI, 0.0), 1.0, 0.001)
	assert_almost_eq(LightShape.strength(Vector2(0.5, 0), PI, 0.0), 0.5, 0.001)
	assert_eq(LightShape.strength(Vector2(1.0, 0), PI, 0.0), 0.0)


func test_a_cone_is_dark_beside_its_beam() -> void:
	assert_almost_eq(LightShape.strength(Vector2(0.5, 0), 0.5, 0.1), 0.5, 0.001)
	assert_eq(LightShape.strength(Vector2(0, 0.5), 0.5, 0.1), 0.0)


func test_the_picture_of_a_light_matches_its_strength() -> void:
	var image: Image = LightShape.texture(0.5, 0.1).get_image()
	for pixel: Vector2i in [Vector2i(200, 128), Vector2i(128, 200), Vector2i(180, 145)]:
		var place: Vector2 = (Vector2(pixel) + Vector2(0.5, 0.5) - Vector2(128, 128)) / 128.0
		var expected: float = LightShape.strength(place, 0.5, 0.1)
		assert_almost_eq(image.get_pixelv(pixel).r, expected, 0.01)


func test_the_day_is_bright_and_the_night_is_not() -> void:
	assert_almost_eq(AmbientLight.sky_exposure(&"day", 0.4), 1.0, 0.001)
	assert_lt(AmbientLight.sky_exposure(&"night", 0.5), 0.15)
	var dusk: float = AmbientLight.sky_exposure(&"dusk", 0.5)
	assert_between(dusk, 0.3, 0.7)


func test_light_does_not_jump_between_phases() -> void:
	var phases: Array[StringName] = [&"dawn", &"day", &"dusk", &"night"]
	for index: int in phases.size():
		var end: Color = AmbientLight.sky(phases[index], 1.0)
		var start: Color = AmbientLight.sky(phases[(index + 1) % phases.size()], 0.0)
		assert_true(end.is_equal_approx(start), "after %s" % phases[index])


func test_exposure_near_a_lamp_and_away_from_it() -> void:
	_lamp(Vector2.ZERO, 0.5)
	await wait_physics_frames(2)
	assert_almost_eq(_exposure(Vector2(80, 0)), 0.5 + _night(), 0.001, "half way out")
	assert_almost_eq(_exposure(Vector2(200, 0)), _night(), 0.001, "past its radius")
	assert_almost_eq(_senses.light_at(Vector2(80, 0), Layers.Level.STREET).y, 0.25, 0.001)


func test_walls_and_height_levels_stop_light() -> void:
	_lamp(Vector2.ZERO)
	_wall(Vector2(50, 0))
	await wait_physics_frames(2)
	assert_almost_eq(_exposure(Vector2(80, 0)), _night(), 0.001, "behind the wall")
	assert_gt(_exposure(Vector2(0, 80)), 0.5, "beside the wall")
	assert_almost_eq(_exposure(Vector2(0, 80), Layers.Level.ROOF), _night(), 0.001)


func test_a_plain_light_in_the_group_counts() -> void:
	var light: PointLight2D = PointLight2D.new()
	light.texture = LightShape.texture(PI, 0.0)
	light.add_to_group(Groups.LIGHT_SOURCE)
	_world.add_child(light)
	await wait_physics_frames(2)
	assert_almost_eq(_exposure(Vector2(64, 0)), 0.5 + _night(), 0.001)
	light.enabled = false
	assert_almost_eq(_exposure(Vector2(64, 0)), _night(), 0.001)


func test_daylight_stays_out_of_interiors_and_the_underground() -> void:
	GameClock.set_time(1, 12.0)
	var room: InteriorShade = InteriorShade.new()
	room.size = Vector2(100, 60)
	room.daylight = 0.2
	_world.add_child(room)
	await wait_physics_frames(2)
	assert_almost_eq(_exposure(Vector2(45, 25)), 0.2, 0.001)
	assert_almost_eq(_exposure(Vector2(45, 35)), 1.0, 0.001)
	assert_lt(_exposure(Vector2(300, 0), Layers.Level.BELOW), 0.1)


func test_weather_darkens_the_day() -> void:
	GameClock.set_time(1, 12.0)
	watch_signals(_lighting)
	_lighting.set_weather(1.0, 0.0)
	await wait_physics_frames(2)
	assert_signal_emitted_with_parameters(_lighting, "weather_changed", [1.0, 0.0])
	assert_almost_eq(_exposure(Vector2.ZERO), 0.75, 0.01)


func test_sensors_are_written() -> void:
	_lamp(Vector2.ZERO)
	var dummy: SensesDummy = SensesDummy.new()
	_world.spawn(dummy, Vector2(80, 0), Layers.Level.STREET)
	await wait_physics_frames(3)
	assert_almost_eq(LightSensor.of(dummy).exposure, 0.5 + _night(), 0.001)


func test_only_the_nearest_lights_cast_shadows(
	quality: String = use_parameters(["high", "medium", "low"])
) -> void:
	Settings.set_value(LightingSystem.SHADOWS, quality)
	var limit: int = Content.tuning(&"senses").integer("lights.max_shadows.%s" % quality)
	var lamps: Array[WorldLight] = []
	for index: int in limit + 2:
		lamps.append(_lamp(Vector2(index * 1000.0, 0)))
	var shadowless: WorldLight = _lamp(Vector2.ZERO)
	shadowless.casts_shadow = false
	shadowless.shadow_enabled = false
	await wait_process_frames(2)
	var casting: Array[WorldLight] = lamps.filter(
		func(lamp: WorldLight) -> bool: return lamp.shadow_enabled
	)
	assert_eq(casting.size(), limit)
	assert_false(lamps[-1].shadow_enabled, "the furthest lost its shadow")
	assert_false(shadowless.shadow_enabled)
	Settings.reset_to_default(LightingSystem.SHADOWS)
	for lamp: WorldLight in lamps:
		lamp.queue_free()
	shadowless.queue_free()
	await wait_process_frames(1)


## The picture leaves out what cannot be lit, so it has to agree with the rule everywhere.
func test_the_picture_of_a_light_is_the_rule() -> void:
	var half: float = LightShape.TEXTURE_SIZE / 2.0
	for degrees: float in [10.0, 26.0, 64.0, 170.0, 200.0, 360.0]:
		var half_angle: float = deg_to_rad(degrees) / 2.0
		var image: Image = LightShape.texture(half_angle, 0.1).get_image()
		var wrong: int = 0
		for y: int in LightShape.TEXTURE_SIZE:
			for x: int in LightShape.TEXTURE_SIZE:
				var offset: Vector2 = Vector2(x + 0.5 - half, y + 0.5 - half) / half
				var value: int = roundi(LightShape.strength(offset, half_angle, 0.1) * 255.0)
				wrong += 0 if image.get_pixel(x, y).r8 == value else 1
		assert_eq(wrong, 0, "%d degrees" % roundi(degrees))


func test_flashes_and_lamps_draw_from_the_same_shadow_budget() -> void:
	for i: int in 14:
		_lamp(Vector2(90 * i, 0))
	for i: int in 15:
		var flash := PointLight2D.new()
		flash.texture = Assets.texture(&"sprite.fx.light_round")
		flash.position = Vector2(i * 5, 100)
		flash.shadow_enabled = true
		flash.add_to_group(Groups.LIGHT_SOURCE)
		_world.add_child(flash)
	for quality: String in ["low", "medium", "high"]:
		Settings.set_value(LightingSystem.SHADOWS, quality)
		await wait_process_frames(2)
		var count := 0
		for node: Node in get_tree().get_nodes_in_group(Groups.LIGHT_SOURCE):
			if (node as PointLight2D).shadow_enabled:
				count += 1
		assert_eq(count, Content.tuning(&"senses").integer("lights.max_shadows." + quality))
		assert_lte(count, 12)
	Settings.reset_to_default(LightingSystem.SHADOWS)


func test_patterns_retain_the_radius_and_sensor_curve() -> void:
	var lamp := _lamp(Vector2.ZERO)
	for mask: StringName in [
		&"sprite.fx.light_window", &"sprite.fx.light_slats", &"sprite.fx.light_cage"
	]:
		lamp.fixture = mask
		lamp.refresh()
		assert_eq(lamp.texture, Assets.texture(mask))
		assert_almost_eq(lamp.texture.get_width() * lamp.texture_scale, Units.m(10.), .01)
		assert_almost_eq(lamp.strength_at(Vector2(80, 0)), .5, .001)
		assert_eq(lamp.strength_at(Vector2(160, 0)), 0.)


func test_a_contact_shadow_stays_with_a_replaced_or_hidden_panel() -> void:
	var visual := Node2D.new()
	_world.add_child(visual)
	GroundShade.track(visual)
	var panel := ThingMotion.part(visual, &"sprite.world.container")
	GroundShade.track(visual)
	assert_eq(panel.get_child_count(), 1)
	var footprint := panel.get_child(0) as GroundShade
	assert_true(footprint.show_behind_parent)
	panel.hide()
	assert_false(footprint.is_visible_in_tree())
	panel.free()
	assert_false(is_instance_valid(footprint))
	assert_false(GroundShade.casts("sprite.world.puddle_2"))
	assert_true(GroundShade.casts("sprite.world.car_sedan_olive"))


func test_a_street_comes_on_in_stages() -> void:
	assert_true(MapLight.burns_at(21.8, 0.0))
	assert_false(MapLight.burns_at(21.8, 1.0))
	assert_true(MapLight.burns_at(23., 1.0))
	assert_false(MapLight.burns_at(12., .5))
