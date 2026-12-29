extends ScenarioTest
## A bot takes the boat down the river with real input, in a storm and in a blackout.

## South of the island, past the rocks, and through the gap in the boom.
const SOUTH: Array[Vector3] = [
	Vector3(30, 22, 0),
	Vector3(44, 26, 0),
	Vector3(64, 26, 0),
	Vector3(80, 21, 0),
	Vector3(97, 21, 0),
	Vector3(124, 22, 0),
	Vector3(146, 29, 0),
	Vector3(168, 32.5, 0),
	Vector3(190, 34, 0),
	Vector3(206, 32.5, 0),
	Vector3(212, 34.5, 0),
	Vector3(222, 33.5, 0),
	Vector3(238, 28, 0),
	Vector3(262, 22, 0),
	Vector3(290, 14, 0),
	Vector3(318, 16, 0),
	Vector3(334, 15.8, 0),
	Vector3(346, 17, 1),
	Vector3(380, 22, 1),
]

var ended: Array[StringName] = []


func before_each() -> void:
	ended.clear()
	RiverEvents.bus().run_ended.connect(_note)


func after_each() -> void:
	RiverEvents.bus().run_ended.disconnect(_note)
	super()


func _note(_course: StringName, result: StringName) -> void:
	ended.append(result)


func _run() -> RiverRun:
	return RiverRun.current(get_tree())


func _flag(flag: StringName) -> bool:
	return QuestLog.current(get_tree()).has_flag(flag)


func _go_down_the_river(sandbox_name: String) -> void:
	await open_sandbox(sandbox_name)
	await seconds(0.1)
	var rain: float = LightingSystem.current(get_tree()).rain
	assert_eq(rain > 0.9, _run().is_storm, "it rains in a storm")
	var boat: Boat = _run().boat
	var left: Array[String] = []
	boat.health.damaged.connect(
		func(_info: DamageInfo) -> void:
			var at: Vector2 = boat.global_position - _run().course.bounds().position
			var where: Vector2i = Vector2i(at / Units.PER_METRE)
			left.append("%d at %s" % [roundi(boat.health.health), where])
	)
	var is_over: bool = await RiverPilot.new(get_tree()).follow(SOUTH, 240.0)
	gut.p("Hull left: %s" % ", ".join(left))
	assert_true(is_over, "the trip ended")
	assert_eq(ended, [RiverEvents.FINISHED] as Array[StringName])


func test_a_bot_escapes_in_a_storm() -> void:
	await _go_down_the_river("river/storm")
	assert_true(_flag(&"river.out"))
	assert_true(_flag(RiverRun.RAN_STORM))
	assert_false(_flag(RiverRun.RAN_DARK))
	assert_eq(LightingSystem.current(get_tree()).rain, 0.0, "the rain stays on the river")


func test_a_bot_escapes_in_a_blackout() -> void:
	await _go_down_the_river("river/blackout")
	assert_true(_flag(&"river.out"))
	assert_true(_flag(RiverRun.RAN_DARK))
	assert_false(_flag(RiverRun.RAN_STORM))


func test_the_trial_goes_round_the_buoys_and_hurts_nobody() -> void:
	await open_sandbox("river/trial")
	var boat: Boat = _run().boat
	boat.health.apply_damage(DamageInfo.create(500.0, DamageInfo.BLUNT))
	assert_eq(boat.health.health, boat.health.max_health)
	var buoys: Array[Vector3] = [
		Vector3(24.5, 24.5, 1), Vector3(44.5, 14.5, 1), Vector3(64.5, 24.5, 1)
	]
	buoys.append(Vector3(44.5, 34.5, 1))
	assert_true(await RiverPilot.new(get_tree()).follow(buoys, 60.0))
	assert_true(_flag(&"river.trialled"))
	assert_eq(ended, [RiverEvents.FINISHED] as Array[StringName])
	assert_true((player_of() as PlayerController).has_control())


func test_a_wreck_washes_the_player_up_where_they_set_off() -> void:
	await open_sandbox("river/blackout")
	var run: RiverRun = _run()
	var player: Node2D = player_of()
	assert_true(run.has_cover())
	assert_false((player as PlayerController).has_control())
	run.boat.health.apply_damage(DamageInfo.create(500.0, DamageInfo.PIERCE))
	await seconds(2.0)
	assert_false(run.is_open())
	assert_true(_flag(&"river.wrecked"))
	assert_false(_flag(&"river.out"))
	assert_lt(player.global_position.length(), 10.0, "back at the jetty")
	assert_true((player as PlayerController).has_control())
	assert_lt(HealthComponent.of(player).health, HealthComponent.of(player).max_health * 0.4)
	assert_eq(get_tree().get_nodes_in_group(MapLocation.GROUP).size(), 0)
	assert_eq(get_tree().get_nodes_in_group(HumanSystem.UNITS).size(), 0)


func test_the_blackout_darkens_the_lights_but_not_the_craft() -> void:
	await open_sandbox("river/blackout")
	await seconds(1.0)
	var guards: Array[HumanUnit] = _run().course.guards()
	assert_eq(_run().course.craft.size(), 6)
	for unit: HumanUnit in guards:
		assert_eq((unit as HumanMachine).is_powered, unit is RiverPatrol)


func test_a_trip_saved_half_way_begins_again() -> void:
	await open_sandbox("river/storm")
	var run: RiverRun = _run()
	var start: Vector2 = run.boat.global_position
	run.boat.global_position += Vector2(Units.m(60.0), 0.0)
	await seconds(0.2)
	var saved: Dictionary = run.save_state()
	run.load_state(saved)
	await seconds(0.5)
	assert_eq(run.course_name, &"night")
	assert_almost_eq(run.boat.global_position.x, start.x, 40.0)
	assert_eq(run.course.craft.size(), 3)


func test_death_on_the_water_ends_the_trip() -> void:
	await open_sandbox("river/storm")
	var player: PlayerController = player_of() as PlayerController
	HealthComponent.of(player).apply_damage(DamageInfo.create(5000.0, DamageInfo.PIERCE))
	_run().boat.leave()
	player.place(Vector2.ZERO, Layers.Level.STREET)
	await seconds(0.3)
	assert_eq(ended, [RiverEvents.LEFT] as Array[StringName])
	assert_true(_flag(&"river.wrecked"))


func player_of() -> Node2D:
	return sandbox.player
