extends GutTest
## Damage tables, limbs, stagger, knockback and wounds.


func after_each() -> void:
	CombatDamage.tuning().clear_overrides()


func _fighter(profile: StringName = &"default") -> CombatFixture.Mover:
	var fighter: CombatFixture.Mover = CombatFixture.fighter(&"infected", profile)
	add_child_autofree(fighter)
	return fighter


## Moves time on for one component without waiting for real frames.
func _pass_time(component: Node, amount: float) -> void:
	for frame: int in roundi(amount * 60.0):
		component._physics_process(1.0 / 60.0)


func test_resistance_table() -> void:
	var expected: Array[Array] = [
		[&"flesh", DamageInfo.BLUNT, 1.0],
		[&"flesh", DamageInfo.UV, 1.0],
		[&"armoured", DamageInfo.BLUNT, 0.7],
		[&"armoured", DamageInfo.SLASH, 0.3],
		[&"armoured", DamageInfo.PIERCE, 0.5],
		[&"armoured", DamageInfo.SHOCK, 1.0],
		[&"wood", DamageInfo.FIRE, 2.0],
		[&"wood", CombatDamage.BLEED, 0.0],
	]
	for row: Array in expected:
		var share: float = CombatDamage.resistance(row[0] as StringName, row[1] as StringName)
		assert_almost_eq(share, row[2] as float, 0.001, "%s against %s" % [row[1], row[0]])


func test_unknown_material_is_an_error() -> void:
	assert_eq(CombatDamage.resistance(&"jelly", DamageInfo.BLUNT), 1.0)
	assert_push_error("Unknown body material")


func test_every_body_and_moveset_in_the_data_is_complete() -> void:
	var tuning: TuningTable = CombatDamage.tuning()
	for profile: String in tuning.table("bodies"):
		CombatDamage.resistance(
			StringName(tuning.table("bodies." + profile)["material"] as String), DamageInfo.BLUNT
		)
		assert_gt(tuning.number("bodies.%s.poise" % profile), 0.0)
	for id: String in tuning.table("movesets"):
		var moveset: MeleeMoveset = MeleeMoveset.tuned(StringName(id))
		for move: StringName in MeleeMoveset.MOVES:
			for key: String in [
				"damage", "stagger", "knockback_m", "stamina", "lunge_m", "hit_stop_seconds"
			]:
				assert_gte(moveset.number(move, key), 0.0)
			for key: String in ["windup_seconds", "active_seconds", "recovery_seconds", "reach_m"]:
				assert_gt(moveset.number(move, key), 0.0, "%s.%s.%s" % [id, move, key])


func test_armour_reduces_damage() -> void:
	var health: HealthComponent = HealthComponent.of(_fighter(&"heavy"))
	assert_almost_eq(health.apply_damage(CombatFixture.hit(10.0)), 7.0, 0.001)


func test_legs_break_and_slow_the_body() -> void:
	# A fracture by chance would slow it as well.
	CombatDamage.tuning().override("wounds.chance_per_damage", {})
	var fighter: CombatFixture.Mover = _fighter()
	var body: CombatBody = CombatBody.of(fighter)
	watch_signals(body)
	var info: DamageInfo = CombatFixture.hit(20.0)
	info.limb = CombatDamage.LEGS
	assert_almost_eq(HealthComponent.of(fighter).apply_damage(info.copy()), 14.0, 0.001)
	assert_false(body.is_broken(CombatDamage.LEGS))
	assert_eq(fighter.speed_scale(), 1.0)
	HealthComponent.of(fighter).apply_damage(info.copy())
	assert_true(body.is_broken(CombatDamage.LEGS))
	assert_almost_eq(fighter.speed_scale(), 0.3, 0.001)
	HealthComponent.of(fighter).apply_damage(info.copy())
	assert_signal_emit_count(body, "limb_broken", 1)


func test_an_aimed_hit_finds_the_limb_only_where_there_is_one() -> void:
	var info: DamageInfo = CombatFixture.hit(10.0)
	info.meta[CombatDamage.META_AIM_LIMB] = CombatDamage.HEAD
	assert_almost_eq(HealthComponent.of(_fighter()).apply_damage(info.copy()), 15.0, 0.001)
	assert_almost_eq(HealthComponent.of(_fighter(&"player")).apply_damage(info.copy()), 10.0, 0.001)


func test_broken_arms_weaken_attacks() -> void:
	var fighter: CombatFixture.Mover = _fighter()
	var info: DamageInfo = CombatFixture.hit(35.0)
	info.limb = CombatDamage.ARMS
	HealthComponent.of(fighter).apply_damage(info)
	assert_eq(CombatBody.of(fighter).damage_multiplier(), 0.5)


func test_stagger_builds_up_wears_off_and_stops_movement() -> void:
	var fighter: CombatFixture.Mover = _fighter()
	var body: CombatBody = CombatBody.of(fighter)
	var info: DamageInfo = CombatFixture.hit(1.0)
	info.stagger = 30.0
	HealthComponent.of(fighter).apply_damage(info.copy())
	assert_false(body.is_staggered())
	HealthComponent.of(fighter).apply_damage(info.copy())
	assert_true(body.is_staggered())
	assert_eq(fighter.speed_scale(), 0.0)
	_pass_time(CombatBody.of(fighter), 0.75)
	assert_false(body.is_staggered())
	HealthComponent.of(fighter).apply_damage(info.copy())
	_pass_time(CombatBody.of(fighter), 2.17)
	HealthComponent.of(fighter).apply_damage(info.copy())
	assert_false(body.is_staggered(), "old stagger is forgotten")


func test_a_hit_without_damage_still_pushes_and_staggers() -> void:
	var fighter: CombatFixture.Mover = _fighter()
	var info: DamageInfo = CombatFixture.hit(0.0)
	info.stagger = 60.0
	info.knockback = 1.5
	info.direction = Vector2.RIGHT
	HealthComponent.of(fighter).apply_damage(info)
	assert_true(CombatBody.of(fighter).is_staggered())
	_pass_time(CombatBody.of(fighter), 1.0)
	assert_almost_eq(fighter.position.x, Units.m(1.5), 6.0, "pushed about 1.5 metres")


func test_combat_body_takes_over_reactions_from_the_entity() -> void:
	assert_false(_fighter().reacts_to_hits)


func test_bleeding_drains_health_and_can_be_treated() -> void:
	CombatDamage.tuning().override("wounds.bleeding.damage_per_second", 1.0)
	var fighter: CombatFixture.Mover = _fighter()
	var wounds: CombatWounds = CombatWounds.of(fighter)
	var health: HealthComponent = HealthComponent.of(fighter)
	watch_signals(Events.combat)
	wounds.inflict(CombatWounds.BLEEDING)
	assert_signal_emitted_with_parameters(
		Events.combat, "wound_changed", [fighter, CombatWounds.BLEEDING, true]
	)
	_pass_time(wounds, 2.17)
	assert_almost_eq(health.health, 98.0, 0.001)
	assert_true(wounds.treat(CombatWounds.BLEEDING))
	assert_false(wounds.treat(CombatWounds.BLEEDING), "nothing left to treat")
	_pass_time(wounds, 1.17)
	assert_almost_eq(health.health, 98.0, 0.001)


func test_bleeding_stops_by_itself() -> void:
	CombatDamage.tuning().override("wounds.bleeding.seconds", 0.2)
	var wounds: CombatWounds = CombatWounds.of(_fighter())
	wounds.inflict(CombatWounds.BLEEDING)
	_pass_time(wounds, 0.33)
	assert_false(wounds.has(CombatWounds.BLEEDING))


func test_wound_chance_depends_on_type_and_damage() -> void:
	var bleeding: StringName = CombatWounds.BLEEDING
	assert_almost_eq(CombatDamage.wound_chance(DamageInfo.SLASH, bleeding, 25.0), 0.3, 0.001)
	assert_eq(CombatDamage.wound_chance(DamageInfo.BLUNT, bleeding, 25.0), 0.0)
	assert_eq(CombatDamage.wound_chance(DamageInfo.BITE, bleeding, 500.0), 1.0)
	assert_eq(CombatDamage.wound_chance(CombatDamage.BLEED, bleeding, 500.0), 0.0)


func test_a_certain_wound_is_inflicted_and_a_fracture_slows() -> void:
	var fighter: CombatFixture.Mover = _fighter()
	HealthComponent.of(fighter).apply_damage(CombatFixture.hit(60.0, DamageInfo.FALL))
	assert_true(CombatWounds.of(fighter).has(CombatWounds.FRACTURE))
	assert_almost_eq(fighter.speed_scale(), 0.65, 0.001)


func test_injuries_survive_a_save() -> void:
	var hurt: CombatFixture.Mover = _fighter()
	var info: DamageInfo = CombatFixture.hit(45.0)
	info.limb = CombatDamage.LEGS
	HealthComponent.of(hurt).apply_damage(info)
	CombatWounds.of(hurt).inflict(CombatWounds.BLEEDING)
	var saved: String = JSON.stringify(
		[CombatBody.of(hurt).save_state(), CombatWounds.of(hurt).save_state()]
	)
	var loaded: Array = JSON.parse_string(saved)
	var other: CombatFixture.Mover = _fighter()
	CombatBody.of(other).load_state(loaded[0] as Dictionary)
	CombatWounds.of(other).load_state(loaded[1] as Dictionary)
	assert_true(CombatBody.of(other).is_broken(CombatDamage.LEGS))
	assert_true(CombatWounds.of(other).has(CombatWounds.BLEEDING))
