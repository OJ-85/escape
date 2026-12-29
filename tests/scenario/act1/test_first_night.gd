extends RegionStoryTest
## What the first evening teaches: where the house is, that power means light, and that a death
## does not count as a night survived.

const HOUSE: StringName = &"location.millrace.firehouse"
const HIDEOUT: StringName = &"hideout.millrace.firehouse"


func _house() -> MapLocation:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == HOUSE:
			return node as MapLocation
	return null


func _claim_house() -> void:
	await _put(_house().markers(&"hideout")[0])
	Debug.execute("hideout claim")


func _heard(text_key: String) -> bool:
	return NpcRadio.current(get_tree()).history.any(
		func(line: Dictionary) -> bool: return line["text_key"] == text_key
	)


func test_wren_knows_the_way_on_every_map() -> void:
	await _open(&"region.millrace")
	var sides: Array[String] = ["north", "east", "south", "west"]
	var right: Array[String] = sides.filter(
		func(side: String) -> bool:
			return StoryRules.is_met({"if": "way_to", "location": HOUSE, "side": side})
	)
	assert_eq(right.size(), 1, "one direction and no other")
	var way: Vector2 = _house().global_position - _bot.player.global_position
	var along: Dictionary = {
		"north": Vector2.UP, "east": Vector2.RIGHT, "south": Vector2.DOWN, "west": Vector2.LEFT
	}
	assert_gt(way.dot(along[right[0]] as Vector2), 0.0)


func test_the_generator_lights_the_house() -> void:
	await _open(&"region.millrace")
	await _claim_house()
	var lamps: Array[HideoutCeilingLamp] = []
	var world: Node = get_tree().current_scene
	lamps.assign(world.find_children("*", "HideoutCeilingLamp", true, false))
	assert_gt(lamps.size(), 1)
	var power: HideoutPower = HideoutSystem.current(get_tree()).state_of(HIDEOUT).power
	var lit: Callable = func(lamp: HideoutCeilingLamp) -> bool:
		return (lamp.get_parent().get_node("Light") as WorldLight).enabled
	assert_false(lamps.any(lit))
	power.add_fuel(5.0)
	power.switch(true)
	assert_true(
		lamps.any(lit) and power.load_w() > 0.0, "and the panel shows that they use something"
	)
	power.switch(false)
	assert_false(lamps.any(lit))


func test_the_first_death_does_not_count_as_a_night() -> void:
	await _open(&"region.millrace")
	_quests.start(&"quest.act1.engine_house", true)
	await _claim_house()
	await _bot.frames(20)
	assert_eq(_quests.stage_of(&"quest.act1.engine_house"), &"night")
	var home: HideoutState = HideoutSystem.current(get_tree()).state_of(HIDEOUT)
	GameClock.set_time(1, 23.0)
	var death: DeathSystem = DeathSystem.current(get_tree())
	for night: int in 2:
		HealthComponent.of(_bot.player).invulnerable = false
		HealthComponent.of(_bot.player).apply_damage(DamageInfo.create(9999.0, DamageInfo.BLUNT))
		await death.wake()
		await _bot.frames(20)
		if night == 0:
			assert_true(
				home.covers(_bot.player.global_position, LevelBody.level_of(_bot.player)),
				"a claimed house is home, also before the first sleep"
			)
			assert_eq(_quests.stage_of(&"quest.act1.engine_house"), &"night", "still to do")
			assert_true(_quests.has_flag(&"act1.fell"))
	assert_eq(_quests.stage_of(&"quest.act1.engine_house"), &"", "nobody is stuck on it")


func test_answering_ends_the_call() -> void:
	await _open(&"region.millrace")
	var radio: NpcRadio = NpcRadio.current(get_tree())
	radio.send(&"dialogue.act1.static")
	await _bot.seconds(3.0)
	assert_true(radio.is_busy())
	radio.hush(&"npc.act1.wren")
	assert_false(radio.is_busy())
	assert_true(_heard("act1.static.a_2"), "the journal has what was cut off")
