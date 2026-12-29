extends ScenarioTest
## A Nightjar pack hunts across the roofs of the town block.

const LAMP_AT: Vector2 = Vector2(-120, -640)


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
