extends DenTest
## What makes one den unlike another: other ways in and out, water, growth across a passage, a
## heart that lies elsewhere in every run, and saves from before all that.

const CLINIC: StringName = &"den.millrace.clinic"
const STATION: StringName = &"den.millrace.station"
const SCHOOL: StringName = &"den.millrace.school"


func _state(id: StringName) -> DenState:
	return den().state_of(id)


func _level() -> Layers.Level:
	return LevelBody.level_of(player())


## Uses a way at once, without walking there.
func _use(end: DenWay) -> bool:
	player().global_position = end.global_position
	await seconds(0.2)
	var is_used: bool = await bot.use(end, 2.0)
	await seconds(0.3)
	return is_used


func _wade(from: Vector2, speed: float) -> float:
	player().global_position = from
	await seconds(0.2)
	for _frame: int in 90:
		bot.steer(Vector2.RIGHT * speed)
		await bot.frames(1)
	bot.steer(Vector2.ZERO)
	return player().global_position.distance_to(from)


func test_the_heart_lies_where_the_seed_says() -> void:
	await open_den(CLINIC)
	var map: MapLocation = den().def.load_map().instantiate() as MapLocation
	var before: int = Rng.run_seed
	var seen: Dictionary[String, bool] = {}
	for number: int in 24:
		Rng.seed_run(number)
		var spot: String = DenLayout.spot_in_run(CLINIC, map)
		assert_eq(DenLayout.spot_in_run(CLINIC, map), spot, "the same whenever it is asked")
		seen[spot] = true
	Rng.seed_run(before)
	assert_eq(seen.size(), 3, "every spot comes up")
	map.free()


func test_the_other_spots_are_only_growth() -> void:
	for spot: String in ["boiler", "east", "west"]:
		await open_den(CLINIC, spot)
		var hearts: int = (
			things(DenGrowth)
			. filter(func(growth: Node2D) -> bool: return (growth as DenGrowth).is_heart)
			. size()
		)
		assert_eq(hearts, 1, spot)
		assert_eq(things(DenPlug).size(), 1, "one arm of the ring is grown shut")
		sandbox.free()


func test_a_barred_way_opens_from_inside_and_stays_open() -> void:
	await open_den(CLINIC)
	await leave()
	assert_true(await _use(way(&"hatch", false)))
	assert_false(den().is_open(), "it is barred")
	await enter(CLINIC)
	assert_true(await _use(way(&"hatch")))
	assert_eq(_level(), Layers.Level.STREET)
	assert_false(den().is_open())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(den().save_state()))
	den().load_state(saved)
	assert_true(await _use(way(&"hatch", false)))
	assert_true(den().is_open(), "and now it leads in too")
	var end: DenWay = way(&"hatch")
	assert_lt(player().global_position.distance_to(end.global_position), Units.m(1.5))


func test_the_roof_of_the_gym_leads_in_and_not_back() -> void:
	await open_den(SCHOOL)
	await leave()
	watch_signals(DenEvents.bus())
	assert_true(await _use(way(&"skylight", false)))
	assert_true(den().is_open())
	var end: DenWay = way(&"skylight")
	assert_lt(player().global_position.distance_to(end.global_position), Units.m(1.5))
	assert_null(end.get_node_or_null("Interactable"), "nobody climbs back up")
	assert_signal_not_emitted(DenEvents.bus(), "den_woke", "one fall does not wake her")


func test_water_is_slow_and_loud_and_can_be_pumped_out() -> void:
	await open_den(STATION, "island")
	HealthComponent.of(player()).invulnerable = true
	var drain: DenWay = way(&"drain")
	assert_false(await _use(drain), "the drain is under water")
	var from: Vector2 = drain.global_position + Vector2(0.0, Units.m(-3.0))
	watch_signals(Events.senses)
	var careful: float = await _wade(from, 0.4)
	assert_gt(careful, Units.m(0.5))
	assert_eq(den().unrest.value, 0.0, "slow feet make no waves")
	var wet: float = await _wade(from, 1.0)
	assert_gt(den().unrest.value, 0.0, "the pack hears a splash")
	(things(DenPump)[0] as DenPump).start()
	await seconds(Content.tuning(&"dens").number("water.drain_seconds") + 0.5)
	var dry: float = await _wade(from, 1.0)
	assert_gt(dry, wet * 1.3, "faster once it is gone")
	assert_true(await _use(drain), "and the drain can be used")
	assert_eq(_level(), Layers.Level.STREET)
	await enter(STATION, &"", "island")
	assert_false((things(DenWater)[0] as DenWater).covers(from), "it stays dry")


func test_growth_across_a_passage_stops_the_player_until_it_is_cut() -> void:
	await open_den(CLINIC, "east")
	HealthComponent.of(player()).invulnerable = true
	var plug: DenPlug = things(DenPlug)[0] as DenPlug
	var before: Vector2 = plug.global_position + Vector2(Units.m(-2.0), Units.m(1.0))
	var beyond: Vector2 = plug.global_position + Vector2(Units.m(2.0), Units.m(1.0))
	player().global_position = before
	await seconds(0.2)
	assert_false(await walk_to(beyond, 6.0, 2.0))
	# The pack comes through it.
	var hunter: Infected = pack()[0]
	hunter.global_position = beyond
	hunter.behaviour.hear(_noise(before), 1.0)
	assert_true(
		await bot.wait_until(
			func() -> bool: return hunter.global_position.x < plug.global_position.x - 8.0, 10.0
		),
		"it parts for them"
	)
	for infected: Infected in pack():
		infected.queue_free()
	await seconds(0.6)
	assert_true(await bot.use(plug, 5.0))
	await seconds(0.3)
	assert_true(plug.is_cut)
	assert_true(await walk_to(beyond, 6.0, 5.0))
	await leave()
	await enter(CLINIC, &"", "east")
	assert_true((things(DenPlug)[0] as DenPlug).is_cut, "it does not grow back")


func _noise(at: Vector2) -> NoiseEvent:
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = at
	noise.level = Layers.Level.BELOW
	noise.radius_m = 30.0
	return noise


func test_a_save_from_before_the_den_was_rebuilt() -> void:
	await open_den(CLINIC)
	var old: Dictionary = {
		"dens":
		{
			"den.millrace.clinic": {"visited": true, "broken": true, "cleared": false},
			"den.millrace.school": {"visited": true, "broken": true, "cleared": false},
		},
		"inside": "den.millrace.clinic",
		"door": [0.0, 0.0],
	}
	player().global_position = Vector2(300.0, 200.0)
	den().load_state(old)
	await seconds(0.3)
	assert_true(den().is_open())
	assert_eq(player().global_position, Vector2.ZERO, "at the stairs, not inside a wall")
	assert_true(_state(CLINIC).is_cleared, "the heart is not asked for twice")
	await enter(SCHOOL)
	assert_false(_state(SCHOOL).is_cleared, "the gym is still the one they saw")
