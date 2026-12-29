extends HumansScenario
## Scavengers against the player and against the infected.


func test_one_with_a_club_runs_up_and_hits() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(0, 0)
	watch_signals(Events.senses)
	var human: Human = add(&"enemy.scavenger", Vector2(6, 0)) as Human
	assert_true(await until(func() -> bool: return player_health().health < 100.0, 8.0))
	assert_signal_emitted_with_parameters(Events.senses, "player_noticed", [human])
	assert_eq(human.state, Human.State.FIGHT)


func test_one_with_a_gun_aims_first_and_keeps_its_distance() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(-64, 0)
	var human: Human = add(&"enemy.scavenger_gunman", Vector2(5, 0)) as Human
	assert_true(await until(func() -> bool: return human.state == Human.State.FIGHT, 4.0))
	var shots: Array[float] = []
	var count: Callable = func(attacker: Node, kind: StringName) -> void:
		if attacker == human and kind == &"shoot":
			shots.append(human.brain.state_seconds)
	Events.combat.attack_started.connect(count)
	assert_true(await until(func() -> bool: return player_health().health < 100.0, 10.0))
	Events.combat.attack_started.disconnect(count)
	assert_gt(shots[0], human.traits.aim_seconds * 0.9, "a warning before the first shot")
	var gap: float = human.global_position.distance_to(sandbox.player.global_position)
	assert_gt(Units.to_metres(gap), 3.0)


func test_walls_hide_and_a_hidden_player_is_searched_then_forgotten() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(-64, 0)
	var human: Human = add(&"enemy.scavenger_gunman", Vector2(5, 0)) as Human
	assert_true(await until(func() -> bool: return human.state == Human.State.FIGHT, 4.0))
	hide_player()
	assert_true(await until(func() -> bool: return human.state == Human.State.INVESTIGATE, 12.0))
	assert_true(await until(func() -> bool: return human.state == Human.State.IDLE, 20.0))


func test_humans_and_infected_fight_each_other_when_they_meet() -> void:
	await open_sandbox("humans/yard")
	hide_player()
	var guns: Array[HumanUnit] = [
		add(&"enemy.scavenger_gunman", Vector2(4, -1)), add(&"enemy.scavenger", Vector2(4, 1))
	]
	var husks: Array[Infected] = []
	for y: int in 3:
		husks.append(add_infected(&"enemy.sprinter", Vector2(-4, y - 1)))
	# Noted as it happens, because bodies disappear while the others still fight.
	var beaten: Dictionary[int, bool] = {}
	var fallen: Dictionary[String, int] = {"husks": 0}
	for unit: HumanUnit in guns:
		var id: int = unit.get_instance_id()
		var note: Callable = func(_from: Human.State, to: Human.State) -> void:
			# Whoever loses heart runs off the map without dying, and has lost all the same.
			if to in [Human.State.FLEE, Human.State.DEAD]:
				beaten[id] = true
		(unit as Human).state_changed.connect(note)
	for husk: Node in husks:
		HealthComponent.of(husk).died.connect(func(_info: DamageInfo) -> void: fallen["husks"] += 1)
	var hits: Dictionary[String, int] = {"by_guns": 0, "by_husks": 0}
	var count: Callable = func(entity: Node, info: DamageInfo) -> void:
		if entity is Infected and info.source is HumanUnit:
			hits["by_guns"] += 1
		elif entity is HumanUnit and info.source is Infected:
			hits["by_husks"] += 1
	Events.combat.entity_damaged.connect(count)
	var over: Callable = func() -> bool:
		return fallen["husks"] == husks.size() or beaten.size() == guns.size()
	assert_true(await until(over, 60.0), "somebody wins")
	Events.combat.entity_damaged.disconnect(count)
	assert_gt(hits["by_guns"], 0, "humans hurt infected")
	assert_gt(hits["by_husks"], 0, "infected hurt humans")


func test_different_sides_fight_and_mates_do_not() -> void:
	await open_sandbox("humans/yard")
	hide_player()
	var one: HumanUnit = add(&"enemy.scavenger", Vector2(2, 0))
	var two: HumanUnit = add(&"enemy.scavenger", Vector2(3, 0))
	await seconds(1.0)
	assert_false(one.system.is_foe(one, two))
	two.hurtbox.team = &"infected"
	await seconds(2.0)
	assert_eq(two.health.health, two.health.max_health, "the side counts, not the hurtbox")


func test_a_saved_human_comes_back() -> void:
	await open_sandbox("humans/yard")
	hide_player()
	var human: HumanUnit = add(&"enemy.scavenger", Vector2(4, 2))
	await seconds(0.2)
	human.health.apply_damage(DamageInfo.create(20.0, DamageInfo.FALL))
	var id: StringName = human.saveable.save_id
	Services.save.save_game("humans_test")
	human.free()
	assert_true(Services.save.load_game("humans_test"))
	Services.save.respawn_missing(sandbox.world)
	await seconds(0.2)
	var found: Array[Node] = get_tree().get_nodes_in_group(HumanSystem.UNITS)
	assert_eq(found.size(), 1)
	assert_eq((found[0] as HumanUnit).saveable.save_id, id)
	assert_almost_eq((found[0] as HumanUnit).health.health, 50.0, 0.1)


func test_a_map_marker_brings_a_human_or_an_infected() -> void:
	await open_sandbox("humans/yard")
	hide_player()
	for enemy: String in ["enemy.scavenger", "enemy.husk"]:
		var marker: MapMarker = MapMarker.new()
		marker.type = &"spawn"
		marker.props = {"enemy": enemy}
		marker.save_id = StringName("humans.test." + enemy)
		var spawn: HumanSpawn = Extensions.pick(&"map_markers", &"spawn").create() as HumanSpawn
		spawn.map_setup(marker)
		sandbox.world.add_child(spawn)
	await seconds(0.1)
	assert_eq(get_tree().get_nodes_in_group(HumanSystem.UNITS).size(), 1)
	assert_eq(get_tree().get_nodes_in_group(Groups.INFECTED).size(), 1)
