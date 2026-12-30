extends GutTest
## Time of day and seeded randomness.

var _log: Array[String] = []


func before_each() -> void:
	_log.clear()
	GameClock.reset()
	Events.world.phase_changed.connect(_on_phase)
	Events.world.day_started.connect(_on_day)


func after_each() -> void:
	Events.world.phase_changed.disconnect(_on_phase)
	Events.world.day_started.disconnect(_on_day)
	GameClock.reset()
	Rng.seed_run(0)


func _on_phase(_from: StringName, to: StringName) -> void:
	_log.append(String(to))


func _on_day(day: int) -> void:
	_log.append("day %d" % day)


func test_a_new_game_starts_in_the_morning() -> void:
	assert_eq(GameClock.day(), 1)
	assert_almost_eq(GameClock.hour(), 7.0, 0.001)
	assert_eq(GameClock.phase(), GameClock.DAY)


func test_phase_lengths_follow_the_plan() -> void:
	var hours: Dictionary[StringName, int] = {}
	for hour: int in 24:
		GameClock.set_time(1, hour + 0.5)
		hours[GameClock.phase()] = hours.get(GameClock.phase(), 0) + 1
	assert_eq(hours[GameClock.DAY], 14)
	assert_eq(hours[GameClock.DUSK], 2)
	assert_eq(hours[GameClock.NIGHT], 7)
	assert_eq(hours[GameClock.DAWN], 1)


func test_a_long_skip_reports_everything_in_order() -> void:
	GameClock.advance(24.0 * 60.0)
	assert_eq(_log, ["dusk", "night", "dawn", "day 2", "day"] as Array[String])
	assert_eq(GameClock.day(), 2)


func test_the_night_belongs_to_the_day_before() -> void:
	GameClock.advance_to_hour(3.0)
	assert_eq(GameClock.day(), 1)
	assert_true(GameClock.is_night())
	assert_almost_eq(GameClock.phase_progress(), 4.0 / 7.0, 0.001)


func test_small_steps_and_one_big_step_agree() -> void:
	for step: int in 3000:
		GameClock.advance(0.7)
	var small: float = GameClock.total_minutes()
	var small_log: Array[String] = _log.duplicate()
	_log.clear()
	GameClock.reset()
	GameClock.advance(2100.0)
	assert_almost_eq(GameClock.total_minutes(), small, 0.01)
	assert_eq(_log, small_log)


func test_the_same_seed_gives_the_same_streams() -> void:
	Rng.seed_run(42)
	var first: int = Rng.stream(&"loot").randi()
	Rng.seed_run(42)
	Rng.stream(&"weather").randi()
	assert_eq(Rng.stream(&"loot").randi(), first, "other streams do not disturb it")
	Rng.seed_run(43)
	assert_ne(Rng.stream(&"loot").randi(), first)


func test_fixed_generators_ignore_history() -> void:
	Rng.seed_run(42)
	var first: int = Rng.fixed(&"loot", &"crate_1").randi()
	Rng.stream(&"loot").randi()
	assert_eq(Rng.fixed(&"loot", &"crate_1").randi(), first)
	assert_ne(Rng.fixed(&"loot", &"crate_2").randi(), first)


func test_stream_positions_survive_json() -> void:
	Rng.seed_run(-987654321987654321)
	Rng.stream(&"loot").randi()
	var data: Dictionary = JSON.parse_string(JSON.stringify(Rng.save_state()))
	var expected: int = Rng.stream(&"loot").randi()
	Rng.seed_run(1)
	Rng.load_state(data)
	assert_eq(Rng.stream(&"loot").randi(), expected)


func test_going_to_an_hour_always_reaches_it() -> void:
	var dawns: Array[int] = []
	var note: Callable = func(day: int) -> void: dawns.append(day)
	Events.world.day_started.connect(note)
	for index: int in 200:
		dawns.clear()
		GameClock.set_time(1 + index % 40, 7.0)
		GameClock.advance(index * 4.37 + 0.0123)
		GameClock.advance_to_hour(6.0)
		if dawns.size() != 1 or GameClock.phase() != GameClock.DAWN:
			fail_test("no dawn after %d steps" % index)
			break
	Events.world.day_started.disconnect(note)
	assert_eq(dawns.size(), 1)
