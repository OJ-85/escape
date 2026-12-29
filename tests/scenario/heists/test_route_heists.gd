extends RegionStoryTest
## The middle step of every escape route, at its real place: taking the thing brings somebody,
## dying loses it, and getting away wins it.


func _heists() -> HeistSystem:
	return HeistSystem.current(get_tree())


func _hunters() -> int:
	var count: int = 0
	for group: StringName in [Groups.INFECTED, HumanSystem.UNITS]:
		for node: Node in get_tree().get_nodes_in_group(group):
			if not node.is_queued_for_deletion():
				count += 1
	return count


## Lets it run until the first wave is there, dies, and later gets away with the second try.
func _play(quest: StringName, take: Callable, after: StringName) -> void:
	await take.call()
	assert_eq(_quests.stage_of(quest), &"away")
	if is_failing():
		return
	var heist: StringName = _heists().running.id
	var before: int = _hunters()
	await _bot.seconds((_heists().running.waves[0]["after_s"] as float) + 0.7)
	if not _heists().waiting.is_empty():
		await _go_outside()
	assert_gt(_hunters(), before, "somebody comes")
	_heists()._on_player_died(null)
	await _bot.seconds(0.5)
	assert_eq(_quests.stage_of(quest), &"take" if after != &"parts" else &"valve", "try again")
	# Those who came are still about and would break off the second go.
	_quests.finish_objective(quest, &"xray" if after == &"parts" else &"take")
	await _bot.seconds(0.4)
	assert_eq(_heists().state_of(heist), HeistSystem.RUNNING)
	await _bot.seconds(_heists().running.least_seconds)
	assert_eq(_heists().state_of(heist), HeistSystem.RUNNING, "not while the player stays")
	var far: Vector2 = Vector2.RIGHT * Units.m(_heists().running.away_m + 5.0)
	_bot.player.call(&"place", _bot.player.global_position + far, Layers.Level.STREET)
	await _bot.seconds(0.6)
	assert_eq(_heists().state_of(heist), HeistSystem.WON)
	assert_eq(_quests.stage_of(quest), after)


## Deep in a building nobody finds a way in. They come when the player steps out.
func _go_outside() -> void:
	var from: Vector2 = _bot.player.global_position
	for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var at: Vector2 = from + way * Units.m(26.0)
		WorldStreamer.current(get_tree()).load_now(at)
		_bot.player.call(&"place", at, Layers.Level.STREET)
		await _bot.seconds(0.8)
		if _heists().waiting.is_empty():
			return


func _skip_to(quest: StringName, objectives: Array[StringName]) -> void:
	_quests.start(quest, true)
	for id: StringName in objectives:
		_quests.finish_objective(quest, id)
	await _bot.seconds(0.4)
	await _say([])


func _has(item: StringName) -> int:
	return InventoryComponent.of(_bot.player).count_of(item)


func _take_gearbox() -> void:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var port: MapLocation = node as MapLocation
		if port.location_id == &"location.stacks.container_port":
			var at: Vector2 = port.cell_to_world(Vector2i(24, 9))
			WorldStreamer.current(get_tree()).load_now(at)
			_bot.player.call(&"place", at, Layers.Level.STREET)
	await _bot.seconds(0.8)
	for node: Node in get_tree().root.find_children("*", "EncounterSpot", true, false):
		var spot: EncounterSpot = node as EncounterSpot
		if spot.prompt_key == &"heists.river.use":
			assert_true(await _bot.use(spot, 3.0), "took the gearbox")
	await _bot.seconds(0.4)


func test_the_gearbox_at_the_container_port() -> void:
	await _open(&"region.stacks")
	await _skip_to(&"quest.river.engine", [&"magda", &"scrap", &"electronics", &"tape"])
	await _play(&"quest.river.engine", _take_gearbox, &"fit")


func test_the_valve_in_the_hospital() -> void:
	await _open(&"region.brennock")
	await _skip_to(&"quest.signal.mast", [&"look"])
	await _play(&"quest.signal.mast", _use.bind(&"brennock.hospital.xray"), &"parts")
	assert_eq(_has(&"item.signal_valve"), 1)


func test_the_instruments_in_the_drone_shed() -> void:
	await _open(&"region.buffer")
	await _skip_to(&"quest.air.avionics", [])
	await _play(&"quest.air.avionics", _use.bind(&"buffer.drone_shed.log"), &"")
	assert_eq(_quests.state_of(&"quest.air.avionics"), QuestLog.COMPLETED)
	assert_eq(_has(&"item.avionics"), 1)


func test_a_uniform_is_worn_out_of_the_motor_pool() -> void:
	await _open(&"region.buffer")
	await _skip_to(&"quest.paper.uniform", [])
	await _use(&"buffer.motor_pool.uniform")
	assert_eq(_has(PaperDisguise.UNIFORM), 1)
	Debug.execute("disguise on")
	await _bot.seconds(5.0)
	for unit: HumanUnit in HumanSystem.current(get_tree()).units():
		assert_false(unit.is_provoked, "nobody minds a contractor")
	_heists().finish(HeistSystem.LOST)
	await _bot.seconds(0.4)
	assert_eq(_quests.state_of(&"quest.paper.uniform"), QuestLog.COMPLETED, "it was worn, so kept")
