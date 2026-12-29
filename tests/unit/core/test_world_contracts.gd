extends GutTest
## Units, layers and noise falloff.


func test_every_category_and_level_has_its_own_named_bit() -> void:
	var seen: Dictionary[int, bool] = {}
	for level: int in Layers.LEVEL_COUNT:
		for category: String in Layers.Category:
			var bit: int = Layers.bit(
				Layers.Category[category] as Layers.Category, level as Layers.Level
			)
			assert_false(seen.has(bit))
			seen[bit] = true
			var index: int = roundi(log(bit) / log(2.0)) + 1
			var setting: String = "layer_names/2d_physics/layer_%d" % index
			var expected: String = "%s_%s" % [Layers.LEVEL_NAMES[level], category.to_lower()]
			assert_eq(ProjectSettings.get_setting(setting) as String, expected)
	assert_eq(seen.size(), 30)


func test_nav_and_light_bits_match_project_names() -> void:
	assert_eq(Layers.nav_bit(Layers.NavKind.VAULT, Layers.Level.STREET), 1 << 4)
	assert_eq(
		ProjectSettings.get_setting("layer_names/2d_navigation/layer_5") as String, "street_vault"
	)
	assert_eq(Layers.light_bit(Layers.Level.STREET), 1, "the engine's default")
	assert_eq(Layers.light_bit(Layers.Level.ROOF), 4)


func test_metres_convert_both_ways() -> void:
	assert_eq(Units.m(2.0), 64.0)
	assert_eq(Units.to_metres(64.0), 2.0)


func test_noise_fades_with_distance_and_level() -> void:
	var noise: NoiseEvent = NoiseEvent.new()
	noise.radius_m = 10.0
	var street: Layers.Level = Layers.Level.STREET
	assert_eq(noise.loudness_at(Vector2.ZERO, street), 1.0)
	assert_almost_eq(noise.loudness_at(Vector2(Units.m(5.0), 0), street), 0.5, 0.001)
	assert_eq(noise.loudness_at(Vector2(Units.m(10.0), 0), street), 0.0)
	assert_eq(noise.loudness_at(Vector2(Units.m(5.0), 0), Layers.Level.ROOF), 0.0)


func test_world_places_entities_on_their_level() -> void:
	var world: WorldRoot = WorldRoot.new()
	add_child_autofree(world)
	var entity: Node2D = ComponentFixture.entity()
	world.spawn(entity, Vector2(5, 6), Layers.Level.ROOF)
	assert_eq(WorldRoot.current(get_tree()), world)
	assert_eq(LevelBody.level_of(entity), Layers.Level.ROOF)
	assert_eq(entity.get_parent(), world.level_container(Layers.Level.ROOF) as Node)
	assert_eq(entity.z_index, 100)
	world.change_level(entity, Layers.Level.BELOW)
	assert_eq(LevelBody.level_of(entity), Layers.Level.BELOW)
	assert_eq(entity.z_index, -100)
	assert_not_null(LevelBody.of(entity), "still registered after moving")
