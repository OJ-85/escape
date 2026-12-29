extends GutTest
## The definitions of the special types are complete and leave the player a way out.

const SOUNDS: Array[String] = ["call", "special"]


func _types() -> Array[EnemyDef]:
	var result: Array[EnemyDef] = []
	for def: ContentDef in Content.enemies.with_tag(&"special"):
		result.append(def as EnemyDef)
	return result


func test_every_type_has_its_own_voice() -> void:
	assert_gt(_types().size(), 1)
	for def: EnemyDef in _types():
		var type: String = String(def.id).get_slice(".", 1)
		for sound: String in SOUNDS:
			var id: StringName = StringName("sfx.infected.%s_%s" % [type, sound])
			assert_true(Assets.has(id), "%s is there" % id)
		for id: StringName in [def.sound_notice, def.sound_attack, def.sound_hurt]:
			assert_true(Assets.has(id), "%s is there" % id)
		var step: AudioSoundDef = (
			Content.registry(&"sounds").get_def(def.sound_step) as AudioSoundDef
		)
		assert_gt(step.ripple_m, 0.0, "%s can be heard before it is seen" % type)


func test_every_special_warns_before_it_lands() -> void:
	for def: EnemyDef in _types():
		assert_gte(def.param("special_windup_s"), 0.3, String(def.id))
		assert_lt(def.param("call_min_s"), def.param("call_max_s"), String(def.id))


func test_no_single_blow_kills_a_healthy_player() -> void:
	for def: EnemyDef in _types():
		assert_lt(def.attack_damage, 60.0, String(def.id))
		for key: String in def.params:
			if key.ends_with("_damage") and key != "structure_damage":
				assert_lt(def.param(key), 60.0, "%s %s" % [def.id, key])


func test_a_grip_lets_go_before_it_kills() -> void:
	var def: EnemyDef = Content.enemies.get_def(&"enemy.crawler") as EnemyDef
	var bites: int = ceili(def.param("hold_seconds") / def.param("bite_seconds"))
	assert_lt(bites * def.attack_damage, 50.0)
	assert_gt(def.param("hold_speed"), 0.0, "or a dodge would be refused")
