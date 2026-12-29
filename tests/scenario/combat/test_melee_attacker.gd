extends GutTest
## The course of an attack, charging, combos, stamina, blocking, walls and hit-stop.
## Here rather than with the unit tests, because it needs real physics frames, which this
## stage runs faster than real time.

const PIPE_LIGHT_FRAMES: int = 40


func after_each() -> void:
	CombatDamage.tuning().clear_overrides()
	Settings.reset_to_default(&"setting.combat.hit_stop")


func _fighter(
	team: StringName, at: Vector2 = Vector2.ZERO, level: Layers.Level = Layers.Level.STREET
) -> CombatFixture.Mover:
	var fighter: CombatFixture.Mover = CombatFixture.fighter(team, &"default", level)
	fighter.position = at
	add_child_autofree(fighter)
	MeleeAttacker.of(fighter).moveset = MeleeMoveset.tuned(&"pipe")
	return fighter


func _health(fighter: Node) -> float:
	return HealthComponent.of(fighter).health


func test_an_attack_goes_through_its_phases() -> void:
	var melee: MeleeAttacker = MeleeAttacker.of(_fighter(&"player"))
	var seen: Array[MeleeAttacker.State] = []
	melee.state_changed.connect(func(state: MeleeAttacker.State) -> void: seen.append(state))
	assert_true(melee.attack_light())
	await wait_physics_frames(PIPE_LIGHT_FRAMES)
	assert_eq(
		seen,
		[
			MeleeAttacker.State.WINDUP,
			MeleeAttacker.State.ACTIVE,
			MeleeAttacker.State.RECOVERY,
			MeleeAttacker.State.IDLE,
		]
	)


func test_a_swing_hits_in_front_only() -> void:
	var attacker: CombatFixture.Mover = _fighter(&"player")
	var front: CombatFixture.Mover = _fighter(&"infected", Vector2(40, 0))
	var behind: CombatFixture.Mover = _fighter(&"infected", Vector2(-40, 0))
	MeleeAttacker.of(attacker).attack_light()
	await wait_physics_frames(PIPE_LIGHT_FRAMES)
	assert_eq(_health(front), 80.0)
	assert_eq(_health(behind), 100.0)


func test_a_swing_never_lands_on_another_level() -> void:
	for from: Layers.Level in [Layers.Level.BELOW, Layers.Level.STREET, Layers.Level.ROOF]:
		var attacker: CombatFixture.Mover = _fighter(&"player", Vector2.ZERO, from)
		for to: Layers.Level in [Layers.Level.BELOW, Layers.Level.STREET, Layers.Level.ROOF]:
			var target: CombatFixture.Mover = _fighter(&"infected", Vector2(40, 0), to)
			MeleeAttacker.of(attacker).attack_light()
			await wait_physics_frames(PIPE_LIGHT_FRAMES)
			assert_eq(_health(target) < 100.0, from == to, "from level %d to %d" % [from, to])
			target.free()
		attacker.free()


func test_a_swing_does_not_reach_through_walls() -> void:
	var attacker: CombatFixture.Mover = _fighter(&"player")
	var target: CombatFixture.Mover = _fighter(&"infected", Vector2(40, 0))
	var wall: SandboxWall = (
		(load("res://game/core/sandbox/wall.tscn") as PackedScene).instantiate() as SandboxWall
	)
	wall.size = Vector2(4, 100)
	wall.position = Vector2(22, 0)
	add_child_autofree(wall)
	await wait_physics_frames(2)
	MeleeAttacker.of(attacker).attack_light()
	await wait_physics_frames(PIPE_LIGHT_FRAMES)
	assert_eq(_health(target), 100.0)


func test_releasing_early_is_heavy_and_holding_is_charged() -> void:
	var melee: MeleeAttacker = MeleeAttacker.of(_fighter(&"player"))
	watch_signals(melee)
	melee.begin_heavy()
	melee.release_heavy()
	await wait_physics_frames(3)
	assert_signal_emitted_with_parameters(melee, "move_started", [MeleeMoveset.HEAVY])
	melee.cancel()
	melee.begin_heavy()
	await wait_physics_frames(40)
	assert_eq(melee.charge_share(), 1.0)
	melee.release_heavy()
	await wait_physics_frames(3)
	assert_signal_emitted_with_parameters(melee, "move_started", [MeleeMoveset.CHARGED])


func test_the_third_light_attack_is_the_finisher() -> void:
	CombatDamage.tuning().override("movesets.pipe.light.stamina", 0.0)
	var melee: MeleeAttacker = MeleeAttacker.of(_fighter(&"player"))
	var moves: Array[StringName] = []
	melee.move_started.connect(func(move: StringName) -> void: moves.append(move))
	for index: int in 4:
		melee.attack_light()
		await wait_physics_frames(48)
	await wait_physics_frames(40)
	melee.attack_light()
	assert_eq(
		moves, [&"light", &"light", &"light_finisher", &"light", &"light"] as Array[StringName]
	)


func test_an_early_press_is_remembered() -> void:
	var melee: MeleeAttacker = MeleeAttacker.of(_fighter(&"player"))
	watch_signals(melee)
	melee.attack_light()
	await wait_physics_frames(20)
	assert_false(melee.attack_light(), "still busy")
	await wait_physics_frames(16)
	assert_signal_emit_count(melee, "move_started", 2)


func test_attacks_cost_stamina_and_are_refused_without_it() -> void:
	var fighter: CombatFixture.Mover = _fighter(&"player")
	var melee: MeleeAttacker = MeleeAttacker.of(fighter)
	var stamina: MeterComponent = MeterComponent.of(fighter, MeterComponent.STAMINA)
	watch_signals(melee)
	melee.shove()
	assert_eq(stamina.value, 91.0)
	melee.cancel()
	stamina.value = 3.0
	assert_false(melee.attack_light())
	assert_eq(stamina.value, 3.0)
	assert_signal_emitted(melee, "exhausted")
	assert_false(melee.is_busy())


func test_a_shove_staggers_without_harm_and_interrupts() -> void:
	var attacker: CombatFixture.Mover = _fighter(&"player")
	var target: CombatFixture.Mover = _fighter(&"infected", Vector2(28, 0))
	MeleeAttacker.of(target).begin_heavy()
	MeleeAttacker.of(attacker).shove()
	await wait_physics_frames(14)
	assert_eq(_health(target), 100.0)
	assert_eq(MeleeAttacker.of(target).state, MeleeAttacker.State.STAGGER)
	assert_gt(target.position.x, 28.0)


func _hit_from(
	direction: Vector2, amount: float, type: StringName = DamageInfo.BLUNT
) -> DamageInfo:
	var info: DamageInfo = CombatFixture.hit(amount, type)
	info.direction = direction
	info.stagger = 100.0
	return info


func test_a_block_stops_the_front_only() -> void:
	var fighter: CombatFixture.Mover = _fighter(&"player")
	var melee: MeleeAttacker = MeleeAttacker.of(fighter)
	melee.set_blocking(true)
	await wait_physics_frames(2)
	assert_true(melee.is_blocking())
	await wait_physics_frames(15)
	var health: HealthComponent = HealthComponent.of(fighter)
	assert_almost_eq(health.apply_damage(_hit_from(Vector2.LEFT, 20.0)), 3.0, 0.001)
	assert_false(CombatBody.of(fighter).is_staggered())
	assert_almost_eq(MeterComponent.of(fighter, MeterComponent.STAMINA).value, 82.0, 0.001)
	assert_almost_eq(health.apply_damage(_hit_from(Vector2.LEFT, 5.0, DamageInfo.FIRE)), 5.0, 0.001)
	CombatBody.of(fighter).restore()
	await wait_physics_frames(2)
	assert_almost_eq(health.apply_damage(_hit_from(Vector2.RIGHT, 20.0)), 20.0, 0.001)
	assert_true(CombatBody.of(fighter).is_staggered())


func test_a_guard_without_stamina_breaks() -> void:
	var fighter: CombatFixture.Mover = _fighter(&"player")
	var melee: MeleeAttacker = MeleeAttacker.of(fighter)
	watch_signals(melee)
	MeterComponent.of(fighter, MeterComponent.STAMINA).value = 5.0
	melee.set_blocking(true)
	await wait_physics_frames(2)
	var lost: float = HealthComponent.of(fighter).apply_damage(_hit_from(Vector2.LEFT, 20.0))
	# The hit lands whole, and on somebody who has just been thrown off balance.
	assert_almost_eq(lost, 30.0, 0.001)
	assert_signal_emitted(melee, "guard_broken")
	assert_eq(melee.state, MeleeAttacker.State.STAGGER)


func test_the_dead_do_not_attack() -> void:
	var fighter: CombatFixture.Mover = _fighter(&"infected")
	var melee: MeleeAttacker = MeleeAttacker.of(fighter)
	melee.attack_light()
	HealthComponent.of(fighter).apply_damage(CombatFixture.hit(1000.0))
	assert_false(melee.is_busy())
	assert_false(melee.attack_light())


func test_a_weapon_can_bring_its_own_moves() -> void:
	var values: Dictionary = {"light": {"damage": 12, "stagger": 1, "knockback_m": 0}}
	var moveset: MeleeMoveset = MeleeMoveset.new(
		TuningTable.new(&"weapon.test", values), DamageInfo.SLASH
	)
	moveset.damage_scale = 0.5
	var info: DamageInfo = moveset.damage_info(MeleeMoveset.LIGHT, null, &"player")
	assert_eq(info.amount, 6.0)
	assert_eq(info.type, DamageInfo.SLASH)


func test_hit_stop_slows_the_game_and_gives_the_speed_back() -> void:
	var hit_stop: CombatHitStop = CombatHitStop.new()
	add_child_autofree(hit_stop)
	Events.fx.hit_stop_requested.emit(0.05)
	assert_true(hit_stop.is_stopped())
	assert_almost_eq(Engine.time_scale, 0.05, 0.001)
	hit_stop._process(0.06 * Engine.time_scale)
	assert_eq(Engine.time_scale, 1.0)
	Events.fx.hit_stop_requested.emit(0.05)
	hit_stop.free()
	assert_eq(Engine.time_scale, 1.0, "leaving the world restores the speed")


func test_hit_stop_can_be_turned_off() -> void:
	var hit_stop: CombatHitStop = CombatHitStop.new()
	add_child_autofree(hit_stop)
	Settings.set_value(&"setting.combat.hit_stop", false)
	Events.fx.hit_stop_requested.emit(0.05)
	assert_false(hit_stop.is_stopped())
