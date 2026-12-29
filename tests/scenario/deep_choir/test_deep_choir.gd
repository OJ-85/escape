extends ScenarioTest
## The Deep Choir: what the song, the horns and the crescendo do, and that the fight is won with
## the horns and lost without them.

const MINE: StringName = &"den.coldwater.mine"
const BELOW: Layers.Level = Layers.Level.BELOW


func _den() -> DenSystem:
	return DenSystem.current(get_tree())


func _player() -> PlayerController:
	return sandbox.player as PlayerController


func _open(weapon: String = "fire_axe") -> Infected:
	await open_sandbox("coldwater/den_mine")
	Debug.execute("equip %s" % weapon)
	await bot.navigation_settled()
	return _of_kind(&"enemy.deep_choir")[0]


func _of_kind(id: StringName) -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node is Infected and (node as Infected).def_id == id:
			result.append(node as Infected)
	return result


func _mind(choir: Infected) -> DeepChoirBehaviour:
	return choir.behaviour as DeepChoirBehaviour


func _cell(cell: Vector2i) -> Vector2:
	var place: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	return place.cell_to_world(cell)


func _hit(choir: Infected, amount: float) -> float:
	var health: HealthComponent = HealthComponent.of(choir)
	var before: float = health.health
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT, _player(), &"player")
	info.level = BELOW
	(choir.get_node("Hurtbox") as Hurtbox).receive(info)
	return before - health.health


func _wake(choir: Infected) -> void:
	choir.behaviour.investigate(choir.global_position)
	await wait_physics_frames(3)


func test_a_horn_with_power_breaks_the_song() -> void:
	var choir: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	var horn: MineHorn = MineHorn.of_circuit(get_tree(), &"west")
	choir.global_position = horn.global_position + Vector2(0, Units.m(4))
	await _wake(choir)
	assert_true(_mind(choir).is_singing())
	var while_it_sings: float = _hit(choir, 20.0)
	assert_false(horn.sound(), "without power it is only a horn")
	DenBreaker.of_circuit(get_tree(), &"west").throw()
	assert_true(horn.sound())
	assert_false(_mind(choir).is_singing())
	assert_eq(choir.state, Infected.State.STAGGER)
	assert_gt(_hit(choir, 20.0), while_it_sings * 8.0)
	assert_false(_den().power.is_live(&"west"), "the horn takes all the power")
	await seconds(choir.def.param("broken_s") + 0.3)
	assert_true(_mind(choir).is_singing(), "it finds its voice again")


func test_a_horn_far_away_does_nothing() -> void:
	var choir: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	await _wake(choir)
	DenBreaker.of_circuit(get_tree(), &"west").throw()
	assert_false(MineHorn.of_circuit(get_tree(), &"west").sound())
	assert_true(_mind(choir).is_singing())


func test_stone_stops_the_crescendo() -> void:
	var choir: Infected = await _open()
	# West of the pillars in the middle of the gallery, which are two cells thick.
	choir.global_position = _cell(Vector2i(15, 11))
	var health: HealthComponent = HealthComponent.of(_player())
	for is_covered: bool in [true, false]:
		_player().place(_cell(Vector2i(23, 11) if is_covered else Vector2i(15, 17)), BELOW)
		health.health = health.max_health
		await wait_physics_frames(2)
		var ring: DeepChoirRing = DeepChoirRing.new()
		ring.setup(_mind(choir))
		choir.get_parent().add_child(ring)
		ring.global_position = choir.global_position
		while is_instance_valid(ring):
			await wait_physics_frames(1)
		if is_covered:
			assert_eq(health.health, health.max_health, "safe behind the pillar")
		else:
			assert_lt(health.health, health.max_health, "struck in the open")


func test_the_song_feeds_the_viral_load() -> void:
	var choir: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	_player().place(choir.global_position + Vector2(0, Units.m(4)), BELOW)
	var meter: MeterComponent = MeterComponent.of(_player(), MeterComponent.VIRAL_LOAD)
	# The foul air of the den counts too, asleep or awake.
	var start: float = meter.value
	await seconds(2.0)
	var from_the_air: float = meter.value - start
	await _wake(choir)
	start = meter.value
	await seconds(2.0)
	assert_gt(meter.value - start, from_the_air + 0.4)


func test_voices_come_from_the_uncut_growths() -> void:
	var choir: Infected = await _open()
	HealthComponent.of(_player()).invulnerable = true
	# From the way in, the far end of the gallery is not loaded yet.
	_player().place(_cell(Vector2i(18, 7)), BELOW)
	await seconds(1.0)
	var growths: Array[Node] = get_tree().get_nodes_in_group(DenGrowth.GROUP)
	assert_eq(growths.size(), 3)
	(growths[0] as DenGrowth).cut(_player())
	var health: HealthComponent = HealthComponent.of(choir)
	health.apply_damage(DamageInfo.create(health.max_health * 0.4, DamageInfo.FALL))
	await seconds(0.2)
	assert_eq(_of_kind(&"enemy.deep_choir_voice").size(), 2, "one from each that is left")
	health.apply_damage(DamageInfo.create(health.max_health, DamageInfo.FALL))
	await seconds(0.3)
	assert_true(_den().state_of(MINE).is_cleared, "with it everything dies")
	assert_eq(_of_kind(&"enemy.deep_choir_voice").size(), 0)


func test_a_bot_that_uses_the_horns_wins() -> void:
	var choir: Infected = await _open()
	Debug.execute("give bandage 3")
	InventoryComponent.of(_player()).equipment.add(ItemStack.create(&"item.respirator", 1))
	var started: float = Time.get_ticks_msec()
	await DeepChoirTactics.new(bot, _den(), choir).run(300.0)
	await seconds(0.5)
	gut.p(
		(
			"Health left: %.0f, wall time %.0f s"
			% [HealthComponent.of(_player()).health, (Time.get_ticks_msec() - started) / 1000.0]
		)
	)
	assert_false(HealthComponent.of(_player()).is_dead(), "the bot lives")
	assert_true(_den().state_of(MINE).is_cleared, "and the den is dead")


func test_a_bot_that_only_swings_loses() -> void:
	var choir: Infected = await _open()
	NoiseEmitter.of(_player()).emit_noise(&"noise.gunshot")
	assert_false(await bot.fight(choir, 180.0))
	assert_true(HealthComponent.of(_player()).is_dead())
	var health: HealthComponent = HealthComponent.of(choir)
	assert_gt(health.health, health.max_health * 0.5)


func test_it_can_still_be_hurt_after_loading() -> void:
	var choir: Infected = await _open()
	choir.load_state(choir.save_state())
	assert_eq(HealthComponent.of(choir).modifiers.size(), 2, "its body and its song, once each")
	assert_gt(_hit(choir, 200.0), 0.0)
	await _wake(choir)
	assert_true(_mind(choir).break_song())
	assert_gt(_hit(choir, 20.0), 20.0)


func test_the_hum_of_a_live_horn_draws_it() -> void:
	var choir: Infected = await _open()
	await _wake(choir)
	choir.perception.forget()
	choir.set_state(Infected.State.IDLE)
	_player().global_position = _cell(Vector2i(10, 3))
	var horn: MineHorn = MineHorn.of_circuit(get_tree(), &"middle")
	var before: float = choir.global_position.distance_to(horn.global_position)
	_den().power.throw(&"middle")
	await seconds(6.0)
	assert_lt(choir.global_position.distance_to(horn.global_position), before - Units.m(3.0))
