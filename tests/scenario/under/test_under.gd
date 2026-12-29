extends ScenarioTest
## A bot goes below the Line: the crawl with its three charges, the run in front of the falling
## roof on every difficulty, and the ways to fail.

const FINALE: StringName = &"quest.under.finale"

var system: UnderSystem = null
var runner: UnderRunner = null


func after_each() -> void:
	super()
	RunMode.current().set_mode(RunMode.STANDARD)


func _open(mode: StringName = RunMode.STANDARD) -> void:
	RunMode.current().set_mode(mode)
	await open_sandbox("under")
	system = UnderSystem.current(get_tree())
	runner = UnderRunner.new(bot)
	await seconds(0.5)
	assert_true(system.is_open())


func _put(at: Vector2) -> void:
	WorldStreamer.current(get_tree()).load_now(at)
	sandbox.player.call(&"place", at, Layers.Level.BELOW)
	await seconds(0.1)


## Right before the last blast, with everything behind done.
func _to_the_last_fall() -> void:
	system.note_blown(1)
	system.note_blown(2)
	await _put(runner.location().cell_to_world(Vector2i(74, 14)))
	runner.kill_infected()
	await seconds(0.3)


func test_from_the_ladder_to_the_other_side() -> void:
	await _open()
	watch_signals(Events.progress)
	var quests: QuestLog = QuestLog.current(get_tree())
	runner.kill_infected()
	for number: int in [1, 2, 3]:
		assert_true(await runner.open_fall(number), "opened fall %d" % number)
		runner.kill_infected()
	assert_true(system.is_collapsing())
	assert_gt(await runner.run_for_it(), 0.0, "got out")
	await seconds(0.3)
	assert_eq(quests.state_of(FINALE), QuestLog.COMPLETED)
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"under"])


func test_the_run_beats_the_time_of_every_difficulty() -> void:
	for mode: StringName in RunMode.MODES:
		await _open(mode)
		await _to_the_last_fall()
		assert_true(await runner.open_fall(3))
		var par: float = UnderCollapse.par_seconds(system.path().get_baked_length(), mode)
		var health: HealthComponent = HealthComponent.of(sandbox.player)
		var taken: float = await runner.run_for_it()
		gut.p("%s: %.1f s of %.1f s, health %d" % [mode, taken, par, health.health])
		assert_between(taken, 1.0, par - 2.0, mode)
		assert_gt(health.health, 40.0)
		sandbox.free()


func test_whoever_only_jogs_makes_it_on_standard_but_only_just() -> void:
	await _open()
	await _to_the_last_fall()
	assert_true(await runner.open_fall(3))
	var par: float = UnderCollapse.par_seconds(system.path().get_baked_length(), &"standard")
	var taken: float = await runner.run_for_it(false)
	gut.p("jogging: %.1f s of %.1f s" % [taken, par])
	assert_between(taken, par * 0.7, par)


func test_the_roof_buries_whoever_waits_and_the_plan_starts_over() -> void:
	await _open()
	await _to_the_last_fall()
	assert_true(await runner.open_fall(3))
	var health: HealthComponent = HealthComponent.of(sandbox.player)
	assert_true(await bot.wait_until(func() -> bool: return health.is_dead(), 25.0))
	await seconds(0.3)
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	assert_eq(QuestLog.current(get_tree()).state_of(FINALE), QuestLog.FAILED)
	assert_eq(escape.state_of(UnderSystem.ROUTE), EscapeSystem.READY, "the bag is still packed")
	assert_false(system.is_collapsing())
	assert_eq(system.charges_left(), 3)
	# Another try, as after waking up at home.
	health.revive(100.0)
	WorldRoot.current(get_tree()).change_level(sandbox.player, Layers.Level.STREET)
	await seconds(0.3)
	assert_false(system.is_open())
	assert_true(escape.begin(UnderSystem.ROUTE))
	system.enter(Vector2.ZERO)
	await seconds(0.5)
	assert_eq(QuestLog.current(get_tree()).stage_of(FINALE), &"first")
	assert_eq(system.air_share(), 1.0)


func test_what_sleeps_wakes_when_the_lamps_go_out() -> void:
	await _open()
	var sleepers: Array[Infected] = system.infected_inside().filter(
		func(infected: Infected) -> bool: return infected.state == Infected.State.DORMANT
	)
	assert_gt(sleepers.size(), 0)
	assert_eq(system.section_now(), &"west")
	var full: float = system.current_left.full
	await seconds(full - 3.0)
	assert_eq(sleepers[0].state, Infected.State.DORMANT, "asleep while the lamps burn")
	system.turn_relay(&"west")
	await seconds(4.0)
	assert_eq(sleepers[0].state, Infected.State.DORMANT, "the relay bought time")
	system.current_left.advance(full)
	system.current_left.turn(&"west", [0.02] as Array[float])
	await seconds(2.0)
	assert_false(system.current_left.is_live(&"west"))
	assert_ne(sleepers[0].state, Infected.State.DORMANT, "the dark wakes them")


func test_bad_air_uses_the_filters_first() -> void:
	await _open()
	var viral: MeterComponent = MeterComponent.of(sandbox.player, &"viral_load")
	system.note_blown(1)
	system.note_blown(2)
	await _put(runner.location().cell_to_world(Vector2i(74, 14)))
	runner.kill_infected()
	system.air_left = 2.0
	var before: float = viral.value
	await seconds(1.5)
	assert_true(system.is_in_bad_air())
	assert_eq(viral.value, before)
	await seconds(3.0)
	assert_eq(system.air_share(), 0.0)
	assert_gt(viral.value, before + 1.0)


func test_a_save_in_the_middle_of_the_run() -> void:
	await _open()
	await _to_the_last_fall()
	system.note_blown(3)
	await _put(runner.location().cell_to_world(Vector2i(95, 12)))
	system.collapse.front = Units.m(12.0)
	var air: float = system.air_left
	var saved: Dictionary = JSON.parse_string(JSON.stringify(system.save_state()))
	system.load_state(saved)
	await seconds(0.3)
	assert_true(system.is_collapsing())
	assert_almost_eq(Units.to_metres(system.collapse.front), 12.0, 0.1)
	assert_gt(system.collapse.head_start, 0.0, "a moment to find one's feet")
	assert_eq(system.charges_left(), 0)
	assert_almost_eq(system.air_left, air, 0.5)
	assert_true(runner.location().bounds().has_point(sandbox.player.global_position))


func test_the_low_stretch_slows_everybody_down() -> void:
	await _open()
	runner.kill_infected()
	system.note_blown(1)
	await _put(runner.location().cell_to_world(Vector2i(34, 14)))
	assert_eq(system.crawl_factor(), Content.tuning(&"under").number("crawl.speed"))
	await _put(runner.location().cell_to_world(Vector2i(20, 14)))
	assert_eq(system.crawl_factor(), 1.0)
