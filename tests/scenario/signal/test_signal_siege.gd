extends ScenarioTest
## The last night at the mast of Channel 9, played by a defender with a shotgun, and what can go
## wrong in it. The usual checks play a short night. `SIGNAL_MODES` in the environment makes it
## a whole one on these difficulties, for tools/signal/nightly.sh.

const ROUTE: StringName = &"route.signal"
## Some nights of noise in the usual hideout.
const HEAT: float = 30.0

var _system: SignalSystem = null
var _quests: QuestLog = null


func after_each() -> void:
	RunMode.current().set_mode(RunMode.STANDARD)
	Content.tuning(&"signal").clear_overrides()
	super()


func _open(mode: StringName = RunMode.STANDARD) -> void:
	await open_sandbox("signal")
	RunMode.current().set_mode(mode)
	_system = SignalSystem.current(get_tree())
	_quests = QuestLog.current(get_tree())
	await bot.navigation_settled()
	await seconds(1.5)
	assert_eq(_system.stage(), SignalSystem.READY)


func _start() -> void:
	assert_true(await bot.use(SignalTransmitter.current(get_tree())), "reached the transmitter")
	assert_true(_system.is_on_air(), "on the air, or else %s" % _system.trouble())


## A night of about two hours with few infected.
func _make_short() -> void:
	var tuning: TuningTable = Content.tuning(&"signal")
	tuning.override("broadcast.reel_minutes", 24.0)
	tuning.override("broadcast.spare_minutes", 0.0)
	tuning.override("siege.maximum", 14.0)


## Without infected, for tests about the machines.
func _open_quiet() -> void:
	_make_short()
	Content.tuning(&"signal").override("siege.maximum", 0.0)
	await _open()
	await _start()


func test_a_defender_holds_the_mast_until_the_corridor_opens() -> void:
	var modes: String = OS.get_environment("SIGNAL_MODES")
	var is_whole: bool = not modes.is_empty()
	for mode: String in modes.split(" ") if is_whole else PackedStringArray(["standard"]):
		if not is_whole:
			_make_short()
		await _open(StringName(mode))
		Rng.seed_run(maxi(OS.get_environment("SIGNAL_SEED").to_int(), 1))
		if is_whole:
			Events.hideout.heat_changed.emit(&"hideout.signal_test", HEAT)
		else:
			# Leaves about half an hour to spare, because fights differ a little from run to run.
			GameClock.advance_to_hour(4.0)
		var defender: SignalDefender = SignalDefender.new(bot, _system)
		if is_whole:
			defender.prepare()
		await _start()
		var budget: float = _system.plan.budget
		var units: int = _system.plan.units()
		var has_won: bool = await defender.run()
		var hour: float = GameClock.hour()
		gut.p("%s: budget %.0f, units %d, over at %.2f" % [mode, budget, units, hour])
		gut.p(defender.report())
		assert_true(has_won, "%s can be held" % mode)
		assert_eq(defender.trips, 2, "both trips to the roof")


func test_a_tripped_feed_is_reset_on_the_roof() -> void:
	await _open_quiet()
	Debug.execute("signal trip")
	assert_eq(_system.trouble(), SignalSystem.Trouble.FEED)
	(sandbox.player as PlayerController).place(
		_system.mast.location.cell_to_world(Vector2i(28, 22)), Layers.Level.ROOF
	)
	WorldStreamer.current(get_tree()).load_now(sandbox.player.global_position)
	await seconds(0.5)
	var feed: SignalFeed = sandbox.find_children("*", "SignalFeed", true, false)[0] as SignalFeed
	assert_true(await bot.use(feed, 10.0), "reached the breaker")
	assert_true(_system.is_on_air(), "on the air again, or else %s" % _system.trouble())


func test_whatever_is_missing_takes_it_off_the_air() -> void:
	await _open_quiet()
	var power: HideoutPower = _system.mast.home().power
	power.switch(false)
	assert_eq(_system.trouble(), SignalSystem.Trouble.POWER)
	var sent: float = _system.broadcast.minutes
	await seconds(1.0)
	assert_eq(_system.broadcast.minutes, sent, "nothing goes out")
	power.switch(true)
	assert_true(_system.is_on_air())
	var transmitter: SignalTransmitter = SignalTransmitter.current(get_tree())
	transmitter.health.apply_damage(DamageInfo.create(9999.0, DamageInfo.BLUNT))
	assert_eq(_system.trouble(), SignalSystem.Trouble.BROKEN)
	await seconds(1.0)
	assert_true(await bot.use(transmitter, 10.0), "rebuilt it")
	assert_true(_system.is_on_air(), "on the air again, or else %s" % _system.trouble())
	(sandbox.player as PlayerController).place(
		_system.mast.location.cell_to_world(Vector2i(-6, 30)), Layers.Level.STREET
	)
	assert_eq(_system.trouble(), SignalSystem.Trouble.NOBODY)


func test_it_does_not_start_when_the_night_is_too_short() -> void:
	await _open()
	GameClock.advance_to_hour(3.0)
	assert_eq(_system.start_problem(), &"signal.toast.too_late")
	assert_false(_system.start())
	GameClock.advance_to_hour(12.0)
	assert_eq(_system.start_problem(), &"signal.toast.too_light")
	assert_eq(_system.stage(), SignalSystem.READY, "another night will do")


func test_a_lost_night_goes_back_to_the_board_and_can_be_tried_again() -> void:
	await _open_quiet()
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	GameClock.advance_to_hour(7.05)
	await seconds(1.5)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY, "with everything still packed")
	assert_null(_system.plan)
	GameClock.advance_to_hour(23.1)
	assert_true(escape.begin(ROUTE))
	await seconds(1.5)
	assert_eq(_system.stage(), SignalSystem.READY)
	_system.mast.home().power.add_fuel(10.0)
	_system.mast.home().power.switch(true)
	await _start()
	assert_eq(_system.broadcast.reel, 0, "from the first reel again")


func test_a_siege_survives_saving() -> void:
	_make_short()
	await _open()
	await _start()
	await seconds(3.0)
	_system.broadcast.is_feed_up = false
	var state: Dictionary = JSON.parse_string(JSON.stringify(_system.save_state())) as Dictionary
	var units: int = _system.plan.units()
	assert_gt(units, 0)
	var minutes: float = _system.broadcast.minutes
	assert_gt(minutes, 0.0)
	_system.plan = null
	_system.broadcast = SignalBroadcast.new()
	_system.load_state(state)
	assert_almost_eq(_system.broadcast.minutes, minutes, 0.001)
	assert_true(_system.broadcast.is_loaded)
	assert_false(_system.broadcast.is_feed_up)
	assert_eq(_system.plan.units(), units)
