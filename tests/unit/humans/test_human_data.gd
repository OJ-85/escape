extends GutTest
## The definitions of human enemies, and the rules that are plain arithmetic.


func _defs() -> Array[ContentDef]:
	return Content.enemies.with_tag(&"human")


func test_every_type_has_a_body_a_side_and_known_params() -> void:
	assert_gt(_defs().size(), 1)
	for content: ContentDef in _defs():
		var def: EnemyDef = content as EnemyDef
		var unit: Node = autofree((load(def.scene) as PackedScene).instantiate())
		assert_true(unit is HumanUnit, "%s scene" % def.id)
		assert_true(Content.tuning(&"humans").table("foes").has(String(def.team)), def.team)
		# An unknown param is an engine error, which fails this test.
		assert_not_null(HumanTraits.of(def), String(def.id))


func test_an_unknown_param_is_an_error() -> void:
	var def: EnemyDef = EnemyDef.new()
	def.params = {"burts": 3}
	HumanTraits.new(def)
	assert_push_error("unknown param burts")


func test_a_gun_keeps_what_its_type_does_not_change() -> void:
	var def: EnemyDef = Content.enemies.get_def(&"enemy.scavenger_gunman") as EnemyDef
	var gun: WeaponDef = HumanTraits.of(def).weapon_def()
	var pistol: WeaponDef = Content.weapons.get_def(&"weapon.pistol") as WeaponDef
	assert_eq(gun.range_m, pistol.range_m)
	assert_eq(gun.sound, pistol.sound)
	assert_ne(gun.damage, pistol.damage)
	assert_eq(pistol.magazine, 8, "the player's weapon stays as it is")


func test_nobody_kills_a_healthy_player_with_one_burst() -> void:
	for content: ContentDef in _defs():
		var traits: HumanTraits = HumanTraits.of(content as EnemyDef)
		if traits.has_gun():
			var gun: WeaponDef = traits.weapon_def()
			assert_lt(gun.damage * gun.pellets * traits.burst, 50.0, String(content.id))
