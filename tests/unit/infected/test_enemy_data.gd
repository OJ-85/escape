extends GutTest
## Definitions, and the rules that are plain arithmetic.


func test_every_type_can_be_built() -> void:
	assert_gt(Content.enemies.size(), 1)
	for def: ContentDef in Content.enemies.all():
		var enemy: EnemyDef = def as EnemyDef
		assert_true(ResourceLoader.exists(enemy.scene), "%s scene" % enemy.id)
		if enemy.behaviour != "":
			var brain: Object = (load(enemy.behaviour) as GDScript).new() as Object
			assert_true(brain is InfectedBehaviour, "%s behaviour" % enemy.id)


func test_the_player_dies_to_four_to_six_basic_hits() -> void:
	for id: StringName in [&"enemy.husk", &"enemy.sprinter"]:
		var def: EnemyDef = Content.enemies.get_def(id) as EnemyDef
		assert_between(ceili(100.0 / def.attack_damage), 4, 6, String(id))


func test_darkness_shortens_sight() -> void:
	var def: EnemyDef = EnemyDef.new()
	def.sight_range_m = 10.0
	def.dark_sight_share = 0.2
	assert_almost_eq(InfectedPerception.sight_range_m(def, 1.0), 10.0, 0.001)
	assert_almost_eq(InfectedPerception.sight_range_m(def, 0.0), 2.0, 0.001)
	assert_almost_eq(InfectedPerception.sight_range_m(def, 0.5), 6.0, 0.001)


func test_sunlight_blends_at_dawn_and_dusk() -> void:
	assert_eq(InfectedSystem.sunlight_at(&"day", 0.5), 1.0)
	assert_eq(InfectedSystem.sunlight_at(&"night", 0.5), 0.0)
	assert_almost_eq(InfectedSystem.sunlight_at(&"dawn", 0.25), 0.25, 0.001)
	assert_almost_eq(InfectedSystem.sunlight_at(&"dusk", 0.25), 0.75, 0.001)


func test_a_missing_param_is_an_error() -> void:
	assert_eq(EnemyDef.new().param("nope"), 0.0)
	assert_push_error("no param nope")
