extends ScenarioTest
## The one choice on each escape route, and what it does to the last night.


func _flag(flag: StringName, value: bool = true) -> void:
	QuestLog.current(get_tree()).set_flag(flag, value)


func test_a_paid_boom_sleeps() -> void:
	await open_sandbox("river/blackout")
	var run: RiverRun = RiverRun.current(get_tree())
	run.close()
	await wait_physics_frames(3)
	_flag(RiverRun.BLACKOUT, false)
	MilitarySystem.current(get_tree()).restore_all()
	if RiverStorms.is_storm(GameClock.day()):
		GameClock.set_time(GameClock.day() + 1, GameClock.hour())
	assert_false(run.has_cover())
	_flag(RiverRun.PAID)
	assert_true(run.has_cover(), "it is a way to go on any night")
	run.start(&"night", Vector2.ZERO)
	await seconds(0.2)
	var boom: MapLocation = run.course.maps.back() as MapLocation
	assert_gt(run.course.craft.size(), 0, "upriver nobody was paid")
	for unit: RiverPatrol in run.course.craft:
		assert_false(boom.bounds().has_point(unit.global_position), "nobody puts out there")
	var end: Vector2 = Vector2(boom.bounds().position.x, boom.bounds().get_center().y)
	assert_null(run.course.launch_ahead(end, 5.0), "and nobody can be called")
	var military: MilitarySystem = MilitarySystem.current(get_tree())
	assert_false(military.is_live(boom.location_id))
	assert_true(military.is_live(run.course.maps[0].location_id))


func test_the_fan_clears_the_air_and_shortens_the_light() -> void:
	await open_sandbox("under")
	var system: UnderSystem = UnderSystem.current(get_tree())
	await seconds(0.5)
	var usual: float = system.current_left.full
	var door: Vector2 = sandbox.player.global_position
	_flag(UnderSystem.FAN)
	system.open(door)
	await seconds(0.2)
	assert_lt(system.current_left.full, usual)
	system.air_left = 0.0
	system._refresh_air()
	assert_gt(system._bad_air.size(), 0)
	for air: ViralAir in system._bad_air:
		assert_eq(air.points_per_second, 0.0)


func test_without_the_lieutenant_the_tent_watches_hands() -> void:
	await open_sandbox("escape/paper")
	var disguise: PaperDisguise = PaperDisguise.current(get_tree())
	disguise.suspicion = 0.4
	assert_false(disguise.is_suspected())
	_flag(PaperDisguise.TRANSFERRED)
	assert_true(disguise.is_suspected())
	Debug.execute("paper")
	await seconds(1.0)
	var shift: PaperCheckpoint = PaperCheckpoint.current(get_tree())
	assert_true(shift.is_open())
	assert_false(shift.cast.has(PaperCheckpoint.DROST))


func test_the_siren_thins_the_siege_and_brings_troopers() -> void:
	await open_sandbox("signal")
	var system: SignalSystem = SignalSystem.current(get_tree())
	await bot.navigation_settled()
	await seconds(1.5)
	var conditions: NightConditions = NightDirector.current(get_tree()).conditions()
	var usual: float = SignalNight.on(conditions).budget()
	_flag(SignalNight.DECOY)
	assert_lt(SignalNight.on(conditions).budget(), usual)
	system.broadcast.load_reel()
	system.broadcast.advance(system.broadcast.reel_minutes() + 1.0)
	assert_eq(system.broadcast.reel, 1)
	var before: int = HumanSystem.current(get_tree()).units().size()
	system.load_reel()
	await seconds(0.3)
	var wanted: int = before + Content.tuning(&"signal").integer("decoy.troopers")
	assert_eq(HumanSystem.current(get_tree()).units().size(), wanted)
