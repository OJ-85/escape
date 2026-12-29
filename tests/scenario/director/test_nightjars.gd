extends ScenarioTest
## A Nightjar pack hunts across the roofs of the town block.

const LAMP_AT: Vector2 = Vector2(-190, -540)


func _open() -> Array[Infected]:
	await open_sandbox("director/nightjars")
	HealthComponent.of(sandbox.player).invulnerable = true
	WorldStreamer.current(get_tree()).load_now(sandbox.player.global_position)
	var pack: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if (node as Infected).def_id == &"enemy.nightjar":
			pack.append(node as Infected)
		else:
			node.queue_free()
	await bot.navigation_settled()
	return pack


func _mind(hunter: Infected) -> NightjarBehaviour:
	return hunter.behaviour as NightjarBehaviour


func _distance(hunter: Infected) -> float:
	return Units.to_metres(hunter.global_position.distance_to(sandbox.player.global_position))


func test_a_pack_crosses_the_roofs_and_breaks_off_at_the_lamp() -> void:
	var pack: Array[Infected] = await _open()
	assert_eq(pack.size(), 3)
	var roofs: Dictionary[int, bool] = {}
	var hits: Array[StringName] = []
	var count: Callable = func(attacker: Node, kind: StringName) -> void:
		if attacker is Infected:
			hits.append(kind)
	Events.combat.attack_started.connect(count)
	await seconds(0.2)
	_mind(pack[0]).pack.spot(sandbox.player)
	var climbs: NightjarClimbMap = NightjarClimbMap.of(
		NightMapGrid.location_at(get_tree(), sandbox.player.global_position)
	)
	var struck: Callable = func() -> bool:
		for hunter: Infected in pack:
			var level: Layers.Level = LevelBody.level_of(hunter)
			if level == Layers.Level.ROOF:
				roofs[climbs.area_at(hunter.global_position, level)] = true
		return hits.size() >= 3
	assert_true(await bot.wait_until(struck, 40.0), "they reach the player and strike")
	Events.combat.attack_started.disconnect(count)
	assert_gt(roofs.size(), 1, "from another roof")
	for hunter: Infected in pack:
		assert_eq(_mind(hunter).pack, _mind(pack[0]).pack, "one pack")

	# Into the light. They let go and keep away while it burns.
	assert_true(await bot.walk_to(LAMP_AT, 12.0, 15.0))
	var gone: Callable = func() -> bool:
		return pack.all(func(hunter: Infected) -> bool: return _distance(hunter) > 6.5)
	assert_true(await bot.wait_until(gone, 10.0), "they flee the light")
	assert_true(_mind(pack[0]).pack.is_afraid())
	for _look: int in 20:
		await seconds(0.5)
		for hunter: Infected in pack:
			assert_ne(hunter.state, Infected.State.ATTACK, "nobody attacks in the light")


func test_it_follows_from_the_roof_to_the_street() -> void:
	var pack: Array[Infected] = await _open()
	await seconds(0.2)
	(sandbox.player as PlayerController).place(Vector2(100, -368), Layers.Level.STREET)
	_mind(pack[0]).pack.spot(sandbox.player)
	var is_down: Callable = func() -> bool:
		return pack.any(
			func(hunter: Infected) -> bool:
				return LevelBody.level_of(hunter) == Layers.Level.STREET and _distance(hunter) < 6.0
		)
	assert_true(await bot.wait_until(is_down, 30.0), "one climbs down to the player")


func test_only_one_strikes_at_a_time() -> void:
	var pack: Array[Infected] = await _open()
	await seconds(0.2)
	_mind(pack[0]).pack.spot(sandbox.player)
	var most: int = 0
	for _frame: int in 1200:
		await wait_physics_frames(1)
		var striking: int = 0
		for hunter: Infected in pack:
			striking += int(hunter.state == Infected.State.ATTACK)
		most = maxi(most, striking)
	assert_eq(most, 1)


func test_one_that_stands_close_with_its_back_turned_turns_and_strikes() -> void:
	var hunter: Infected = (await _open())[0]
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node != hunter:
			node.queue_free()
	await seconds(0.2)
	WorldRoot.current(get_tree()).change_level(hunter, LevelBody.level_of(sandbox.player))
	hunter.global_position = sandbox.player.global_position + Vector2(Units.m(1.1), 0.0)
	hunter.global_rotation = 0.0
	hunter.perception.sees_target = true
	_mind(hunter).pack.spot(sandbox.player)
	hunter.perception.alert_to(sandbox.player)
	hunter.set_state(Infected.State.CHASE)
	var strikes: Callable = func() -> bool: return hunter.state == Infected.State.ATTACK
	assert_true(await wait_until(strikes, 3.0), "it does not stand there with its back turned")


## One hunter a step away from the player, in the street and in the middle of its hunt.
func _alone() -> Infected:
	var hunter: Infected = (await _open())[0]
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node != hunter:
			node.queue_free()
	(sandbox.player as PlayerController).place(Vector2(100, -368), Layers.Level.STREET)
	WorldRoot.current(get_tree()).change_level(hunter, Layers.Level.STREET)
	await seconds(0.2)
	hunter.global_position = sandbox.player.global_position + Vector2(Units.m(1.4), 0.0)
	_mind(hunter).pack.spot(sandbox.player)
	return hunter


func _blow(damage: float, move: StringName = MeleeMoveset.LIGHT) -> DamageInfo:
	var info: DamageInfo = DamageInfo.create(damage, DamageInfo.BLUNT, sandbox.player, &"player")
	info.meta[CombatDamage.META_MOVE] = move
	return info


func test_one_alone_slips_away_when_hit_and_comes_back() -> void:
	var hunter: Infected = await _alone()
	HealthComponent.of(hunter).apply_damage(_blow(20.0))
	var is_away: Callable = func() -> bool: return _distance(hunter) > 3.5
	assert_true(await bot.wait_until(is_away, 4.0), "it does not stand and trade blows")
	var strikes: Callable = func() -> bool: return hunter.state == Infected.State.ATTACK
	assert_true(await bot.wait_until(strikes, 6.0), "it is not done yet")


func test_its_hide_turns_light_blows() -> void:
	var hunter: Infected = await _alone()
	var health: HealthComponent = HealthComponent.of(hunter)
	var costs: Callable = func(info: DamageInfo) -> float:
		var before: float = health.health
		health.apply_damage(info)
		return before - health.health
	assert_lt(costs.call(_blow(12.0)) as float, 7.0)
	assert_almost_eq(costs.call(_blow(50.0)) as float, 50.0, 0.1)
	var shot: DamageInfo = DamageInfo.create(12.0, DamageInfo.BLUNT, sandbox.player, &"player")
	assert_almost_eq(costs.call(shot) as float, 12.0, 0.1, "only blows by hand")


func test_only_a_shove_stops_its_attack() -> void:
	var hunter: Infected = await _alone()
	hunter.set_state(Infected.State.ATTACK)
	var heavy: DamageInfo = _blow(1.0)
	heavy.stagger = 500.0
	HealthComponent.of(hunter).apply_damage(heavy)
	assert_eq(hunter.state, Infected.State.ATTACK)
	var shove: DamageInfo = _blow(0.0, MeleeMoveset.SHOVE)
	shove.stagger = 500.0
	HealthComponent.of(hunter).apply_damage(shove)
	assert_eq(hunter.state, Infected.State.STAGGER)
