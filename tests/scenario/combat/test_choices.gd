extends GutTest
## What each move is for: parry, shove, light and heavy attacks, and the families of weapons.

const SWING_FRAMES: int = 50


func after_each() -> void:
	CombatDamage.tuning().clear_overrides()


func _fighter(team: StringName, at: Vector2, moves: StringName = &"pipe") -> CombatFixture.Mover:
	var fighter: CombatFixture.Mover = CombatFixture.fighter(team)
	fighter.position = at
	add_child_autofree(fighter)
	MeleeAttacker.of(fighter).moveset = MeleeMoveset.tuned(moves)
	return fighter


func _lost(fighter: Node) -> float:
	var health: HealthComponent = HealthComponent.of(fighter)
	return health.max_health - health.health


func _blow(from: Node, amount: float = 20.0, stagger: float = 20.0) -> DamageInfo:
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT, from, &"infected")
	info.direction = Vector2.LEFT
	info.stagger = stagger
	return info


## Three in a row, each a little further away. Returns what a swing costs each of them.
func _swing_at_three(moves: StringName) -> Array[float]:
	var attacker: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO, moves)
	var crowd: Array[CombatFixture.Mover] = [
		_fighter(&"infected", Vector2(34, 6)),
		_fighter(&"infected", Vector2(24, 0)),
		_fighter(&"infected", Vector2(30, -6)),
	]
	MeleeAttacker.of(attacker).attack_light()
	await wait_physics_frames(SWING_FRAMES)
	var result: Array[float] = [_lost(crowd[1]), _lost(crowd[2]), _lost(crowd[0])]
	attacker.free()
	for each: CombatFixture.Mover in crowd:
		each.free()
	return result


func test_a_swing_stops_after_as_many_bodies_as_the_weapon_gets_through() -> void:
	var knife: Array[float] = await _swing_at_three(&"knife")
	assert_gt(knife[0], 0.0, "the nearest one")
	assert_eq(knife[1] + knife[2], 0.0, "a knife is for one")
	var pipe: Array[float] = await _swing_at_three(&"pipe")
	assert_almost_eq(pipe[1], pipe[0] * 0.6, 0.01, "the second takes less")
	assert_eq(pipe[2], 0.0)
	var axe: Array[float] = await _swing_at_three(&"axe")
	assert_gt(axe[2], axe[0] * 0.5, "an axe cleaves")


func test_a_guard_at_the_last_moment_throws_the_attacker_off_balance() -> void:
	var player: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO)
	var foe: CombatFixture.Mover = _fighter(&"infected", Vector2(30, 0))
	var melee: MeleeAttacker = MeleeAttacker.of(player)
	var stamina: MeterComponent = MeterComponent.of(player, MeterComponent.STAMINA)
	stamina.value = 50.0
	watch_signals(melee)
	await wait_physics_frames(20)
	melee.set_blocking(true)
	await wait_physics_frames(3)
	HealthComponent.of(player).apply_damage(_blow(foe))
	await wait_physics_frames(2)
	assert_eq(_lost(player), 0.0)
	assert_eq(stamina.value, 65.0, "it gives breath back")
	assert_true(CombatBody.of(foe).is_staggered())
	assert_signal_emitted(melee, "parried")


func test_a_guard_held_too_long_or_waved_about_is_no_parry() -> void:
	var player: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO)
	var foe: CombatFixture.Mover = _fighter(&"infected", Vector2(30, 0))
	var melee: MeleeAttacker = MeleeAttacker.of(player)
	watch_signals(melee)
	await wait_physics_frames(20)
	melee.set_blocking(true)
	await wait_physics_frames(16)
	HealthComponent.of(player).apply_damage(_blow(foe))
	melee.set_blocking(false)
	await wait_physics_frames(4)
	melee.set_blocking(true)
	await wait_physics_frames(3)
	HealthComponent.of(player).apply_damage(_blow(foe))
	assert_signal_not_emitted(melee, "parried")
	assert_gt(_lost(player), 0.0)


func test_nobody_parries_a_charge() -> void:
	var player: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO)
	var foe: CombatFixture.Mover = _fighter(&"infected", Vector2(30, 0))
	watch_signals(MeleeAttacker.of(player))
	await wait_physics_frames(20)
	MeleeAttacker.of(player).set_blocking(true)
	await wait_physics_frames(3)
	HealthComponent.of(player).apply_damage(_blow(foe, 45.0, 120.0))
	assert_signal_not_emitted(MeleeAttacker.of(player), "parried")


func test_a_shove_pushes_infected_over_those_behind_them() -> void:
	var attacker: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO)
	var front: CombatFixture.Mover = _fighter(&"infected", Vector2(28, 0))
	# Too far for the hand itself.
	var behind: CombatFixture.Mover = _fighter(&"infected", Vector2(62, 0))
	for each: CombatFixture.Mover in [front, behind]:
		each.add_to_group(Groups.INFECTED)
	MeleeAttacker.of(attacker).shove()
	await wait_physics_frames(14)
	assert_true(CombatBody.of(front).is_staggered())
	assert_true(CombatBody.of(behind).is_staggered())
	assert_eq(_lost(front), 0.0)


func test_a_blow_knocks_a_heavy_attack_out_of_the_hands_but_not_a_light_one() -> void:
	for is_heavy: bool in [true, false]:
		var player: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO)
		var melee: MeleeAttacker = MeleeAttacker.of(player)
		if is_heavy:
			melee.begin_heavy()
			melee.release_heavy()
			await wait_physics_frames(3)
		else:
			melee.attack_light()
		assert_eq(melee.state, MeleeAttacker.State.WINDUP)
		HealthComponent.of(player).apply_damage(_blow(null, 17.0, 10.0))
		assert_eq(melee.is_busy(), not is_heavy)
		player.free()


func test_a_heavy_attack_that_misses_leaves_an_opening() -> void:
	var frames_busy: Array[int] = []
	for distance: float in [30.0, 300.0]:
		var player: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO)
		var target: CombatFixture.Mover = _fighter(&"infected", Vector2(distance, 0))
		var melee: MeleeAttacker = MeleeAttacker.of(player)
		melee.begin_heavy()
		melee.release_heavy()
		await wait_physics_frames(2)
		var frames: int = 0
		while melee.is_busy():
			await wait_physics_frames(1)
			frames += 1
		frames_busy.append(frames)
		player.free()
		target.free()
	assert_gt(frames_busy[1], frames_busy[0] + 5)


func test_a_knife_opens_wounds_and_a_hammer_knocks_down_for_longer() -> void:
	(CombatDamage.tuning().table("movesets.knife")["traits"] as Dictionary)["bleed_chance"] = 1.0
	var attacker: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO, &"knife")
	var target: CombatFixture.Mover = _fighter(&"infected", Vector2(28, 0))
	MeleeAttacker.of(attacker).attack_light()
	await wait_physics_frames(SWING_FRAMES)
	assert_true(CombatWounds.of(target).has(CombatWounds.BLEEDING))
	(CombatDamage.tuning().table("movesets.knife")["traits"] as Dictionary)["bleed_chance"] = 0.45
	var usual: float = CombatDamage.tuning().number("bodies.default.stagger_seconds")
	var blow: DamageInfo = MeleeMoveset.tuned(&"hammer").damage_info(&"heavy", null, &"player")
	watch_signals(CombatBody.of(target))
	HealthComponent.of(target).apply_damage(blow)
	assert_gt(get_signal_parameters(CombatBody.of(target), "staggered")[0] as float, usual * 1.5)


func test_a_spear_keeps_its_target_from_coming_closer() -> void:
	var target: CombatFixture.Mover = _fighter(&"infected", Vector2(28, 0))
	var thrust: DamageInfo = MeleeMoveset.tuned(&"spear").damage_info(&"light", null, &"player")
	HealthComponent.of(target).apply_damage(thrust)
	assert_lt(target.speed_scale(), 0.5)
	await wait_physics_frames(60)
	assert_eq(target.speed_scale(), 1.0)
