extends ScenarioTest
## What the night on the river costs a careful helmsman, and one who only opens the throttle.
## `tools/river/nightly.sh` runs it over more nights through the variables RIVER_*.

const SANDBOXES: Dictionary[String, String] = {
	"storm": "river/storm", "blackout": "river/blackout", "paid": "river/blackout"
}


func _trip(night: String, style: RiverPilot.Style, run_seed: int) -> float:
	var result: Array[StringName] = []
	var note: Callable = func(_c: StringName, how: StringName) -> void: result.append(how)
	RiverEvents.bus().run_ended.connect(note)
	await open_sandbox(SANDBOXES[night])
	# The sandbox has its own seed, so the night is drawn once more.
	Rng.seed_run(run_seed)
	if night == "storm":
		Debug.execute("river storm")
	elif RiverStorms.is_storm(GameClock.day()):
		GameClock.set_time(GameClock.day() + 1, GameClock.hour())
	var run: RiverRun = RiverRun.current(get_tree())
	run.close()
	if night == "paid":
		QuestLog.current(get_tree()).set_flag(RiverRun.BLACKOUT, false)
		Debug.execute("river paid")
	# Two courses in the same place would confuse the navigation for a moment.
	await wait_physics_frames(3)
	run.start(&"night", Vector2.ZERO)
	await seconds(0.1)
	assert_eq(run.is_storm, night == "storm")
	var hull: Array[float] = [1.0]
	var health: HealthComponent = run.boat.health
	var causes: Dictionary[String, int] = {}
	var places: PackedStringArray = []
	_watch(run, places)
	health.damaged.connect(
		func(info: DamageInfo) -> void:
			hull[0] = maxf(health.health / health.max_health, 0.0)
			var cause: String = String(info.type)
			causes[cause] = causes.get(cause, 0) + roundi(info.amount)
	)
	var pilot: RiverPilot = RiverPilot.new(get_tree())
	pilot.style = style
	pilot.wobble_m = 1.0
	var start: int = Engine.get_physics_frames()
	await pilot.follow(RiverPilot.SOUTH, 170.0)
	var time: float = (Engine.get_physics_frames() - start) / 60.0
	RiverEvents.bus().run_ended.disconnect(note)
	if RiverEvents.FINISHED not in result:
		hull[0] = 0.0
	var who: String = "careful" if style == RiverPilot.Style.CAREFUL else "reckless"
	var line: String = "RIVER %s %s seed %d: %d %% of the hull, %.0f s, %s %s"
	gut.p(line % [night, who, run_seed, roundi(hull[0] * 100.0), time, places, causes])
	sandbox.free()
	await wait_physics_frames(3)
	return hull[0]


## Notes where the river was roused, in metres along the course.
func _watch(run: RiverRun, places: PackedStringArray) -> void:
	run.alarm.raised.connect(
		func() -> void:
			var at: Vector2 = run.boat.global_position - run.course.bounds().position
			places.append("%d m" % roundi(Units.to_metres(at.x)))
	)


func _nights(name_of: String, usual: String) -> PackedStringArray:
	var value: String = OS.get_environment(name_of)
	return (value if value != "" else usual).split(",")


func test_care_pays_and_noise_does_not() -> void:
	var seeds: PackedStringArray = _nights("RIVER_SEEDS", "4")
	for night: String in _nights("RIVER_NIGHTS", "storm,blackout"):
		var careful: float = 0.0
		var reckless: float = 0.0
		for run_seed: String in seeds:
			careful += await _trip(night, RiverPilot.Style.CAREFUL, run_seed.to_int())
			reckless += await _trip(night, RiverPilot.Style.RECKLESS, run_seed.to_int())
		careful /= seeds.size()
		reckless /= seeds.size()
		gut.p("RIVER %s: careful %.2f, reckless %.2f" % [night, careful, reckless])
		assert_between(careful, 0.25, 0.9, "care gets through a %s, but not for free" % night)
		assert_lt(reckless, 0.25, "full ahead all the way usually fails in a %s" % night)
