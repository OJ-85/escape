extends InfectedTypesScenario
## The budget: a mixed crowd of 60, all awake and using their specials, inside a frame of 60 per
## second.

const COUNT: int = 60
const FRAMES: int = 240
const COLUMNS: int = 10
## All but the Lurker, whose special is a drop from hiding and not part of a hunt.
const HUNT_WITH_SPECIALS: Array[StringName] = [
	&"enemy.shrieker", &"enemy.spitter", &"enemy.brute", &"enemy.crawler", &"enemy.bloater"
]


func test_a_mixed_crowd_of_60_holds_the_frame_budget() -> void:
	await open_yard()
	health_of(player()).invulnerable = true
	var types: Array[ContentDef] = Content.enemies.with_tag(&"special")
	assert_eq(types.size(), 6)
	var crowd: Array[Infected] = []
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	for index: int in COUNT:
		var cell: Vector2 = Vector2(index % COLUMNS - COLUMNS / 2.0, floorf(index / float(COLUMNS)))
		var at: Vector2 = Vector2(-400, 100) + cell * 44.0
		crowd.append(system.spawn(types[index % types.size()].id, at, Layers.Level.STREET))
	# On top of the 60, two whose specials need the prey close by, and the Bloater to be hurt.
	var close: Vector2 = player().global_position
	crowd.append(system.spawn(&"enemy.crawler", close + Vector2(0, 40), Layers.Level.STREET))
	var bloater: Infected = system.spawn(
		&"enemy.bloater", close + Vector2(0, -60), Layers.Level.STREET
	)
	crowd.append(bloater)
	await wait_physics_frames(3)
	hit(bloater, 90.0)
	for infected: Infected in crowd:
		hunt(infected)
	var kinds: Dictionary[StringName, bool] = {}
	var times: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for _frame: int in FRAMES:
		await get_tree().physics_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		for infected: Infected in crowd:
			if is_instance_valid(infected) and infected.state == Infected.State.ATTACK:
				if (infected.behaviour as InfectedTypeBehaviour).is_special():
					kinds[infected.def_id] = true
		last = Time.get_ticks_usec()
	times.sort()
	# The median, because other checks run on the same machine at the same time.
	var median: float = times[floori(FRAMES / 2.0)]
	gut.p("Frame: median %.2f ms, 95%% %.2f ms" % [median, times[floori(FRAMES * 0.95)]])
	assert_lt(median, 1000.0 / 60.0)
	for id: StringName in HUNT_WITH_SPECIALS:
		assert_has(kinds, id, "used its special during the measurement")
