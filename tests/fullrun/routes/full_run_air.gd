class_name FullRunAir
extends FullRunRoute
## Over the Line, in the helicopter at Tanner Field.

const Autopilot: GDScript = preload("res://tests/unit/air/air_autopilot.gd")
const PILOT: StringName = &"npc.air.pilot"
const MOST_FLIGHTS: int = 8
const DOSES: Dictionary[StringName, int] = {&"item.suppressant": 2}
const CLOTH: Dictionary[StringName, int] = {&"item.cloth": 4, &"item.electronics": 2}
## The night at the field is made for somebody with a gun, so the bot looks for shells for two days.
const DEFENCE: Dictionary[StringName, int] = {&"item.shotgun": 1, &"item.shells": 24}
const DAYS_TO_PREPARE: int = 2


func _init(run: FullRunMain, bot: FullRunBot) -> void:
	super(run, bot)
	id = &"route.air"


func steps_in(region: StringName) -> Array[Array]:
	match region:
		# The log of the crew is one floor below its recorder.
		&"region.brennock":
			return [
				["reads the crew's log", _log],
				["makes the helicopter the plan", _choose],
				["takes the rotor blade", _rotor],
			]
		&"region.coldwater":
			return [
				["looks at the helicopter", _look],
				["wins over the pilot", _pilot],
				["pumps and filters the fuel", _fuel],
				["mends the lights", _lights],
			]
		&"region.buffer":
			return [["steals the instruments", _instruments]]
	return []


func last_steps() -> Array[Array]:
	return [
		["goes back to Coldwater", _go_to(&"region.coldwater")],
		["packs everything", _prepare],
		["holds Tanner Field and flies", _night],
	]


func _log() -> bool:
	return _has(&"air.heard") or await _run._use_side_spot(&"side_spot.heists_log")


func _rotor() -> bool:
	return (
		_run._is_finished("air.rotor")
		or (
			await _run._use_objective("air.rotor", &"take")
			and await _run._until_finished("air.rotor")
		)
	)


func _look() -> bool:
	return _has(&"air.looked") or await _run._use_objective("air.look", &"look")


func _pilot() -> bool:
	if _has(&"air.pilot"):
		return true
	var answers: Array[String] = ["air.pilot.first_c1", "air.pilot.need_c1"]
	if _has(&"air.met_pilot"):
		answers = ["air.pilot.again_c1"]
	if not await _run._gather_for_days(DOSES) or not await _run._visit(PILOT, answers):
		return false
	_me.wanted.erase(&"item.suppressant")
	return _has(&"air.pilot")


func _fuel() -> bool:
	if _me.inventory().count_of(&"item.aviation_fuel") >= 4 or _is_packed(&"fuel"):
		return true
	_me.wanted[&"item.fouled_fuel"] = 4
	if _run._stage("air.fuel") == &"pump":
		if not await _run._use_objective("air.fuel", &"pump"):
			return false
	return (
		await _run._gather_for_days(CLOTH)
		and await _run._craft_at_home(&"recipe.aviation_fuel", 4)
		and _me.wanted.erase(&"item.fouled_fuel")
		and await _run._pack_bag(id)
	)


func _lights() -> bool:
	if _has(&"air.lights"):
		return true
	return (
		await _run._gather_for_days({&"item.electronics": 2})
		and await _run._until_stage("air.lights", "mend")
		and await _run._use_objective("air.lights", &"mend")
		and await _run._until_finished("air.lights")
	)


func _instruments() -> bool:
	return (
		_run._is_finished("air.avionics")
		or await _run._steal("air.avionics", &"take", &"heist.air.instruments")
	)


func _is_packed(need: StringName) -> bool:
	return _run._escape().is_met(id, RouteDef.find(id).need(need))


func _prepare() -> bool:
	await _run._gather_for_days(DEFENCE, DAYS_TO_PREPARE)
	return await _set_out()


## It always holds a dozen shells, for exactly this night. Fetched last, because the bot would
## spend them on whoever it meets before.
func _empty_hangar_shelf() -> void:
	var shelf: MapMarker = _run._marker(&"container", "loot", &"loot.coldwater.hangar")
	if shelf != null and await _run._reach(shelf, 2.0):
		await _me.loot(4, 8.0)


func _night() -> bool:
	if not await _set_out():
		return false
	var plane: MapMarker = _run._marker(&"marker", "id", &"coldwater.tanner.plane")
	if _finale_stage() == &"arrive":
		await _empty_hangar_shelf()
		if not await _run._reach(plane, 5.0):
			return false
		await _run._until_stage("air.finale", "fit")
	if _finale_stage() == &"fit" and not await _run._use_objective("air.finale", &"fit"):
		return false
	if _finale_stage() == &"dusk" and not await _run._use_objective("air.finale", &"rest"):
		return false
	await _run._until_stage("air.finale", "hold")
	_run._checkpoint("night_at_the_field")
	var guard: FullRunAirGuard = FullRunAirGuard.new(_me, plane.global_position())
	await guard.run()
	_run._log.say("  the night ended at %s, %s" % [_finale_stage(), guard.report()])
	if _finale_stage() == &"board":
		await _run._use_place(&"air.helicopter.board")
	# The world stands still in the air, which would stop the bot from waiting.
	_me.bot.interrupted = Callable()
	var is_over: bool = await _fly()
	_me.bot.interrupted = _me.has_to_react
	return is_over


func _fly() -> bool:
	var field: AirField = AirField.current(_tree)
	if not await _me.bot.wait_until(func() -> bool: return field.flight != null, 5.0):
		await _me.cope()
		return false
	var flight: AirFlightLayer = field.flight
	var is_out: Callable = func() -> bool: return GameFlow.state == GameFlow.State.ENDING
	for attempt: int in MOST_FLIGHTS:
		# It remembers when it did something, so every flight needs its own.
		var pilot: Autopilot = Autopilot.new() as Autopilot
		flight.autopilot = pilot.steer
		var is_settled: Callable = func() -> bool:
			return is_out.call() as bool or not is_instance_valid(flight) or flight._is_down
		await _me.bot.wait_until(is_settled, 300.0)
		if is_out.call() as bool or not is_instance_valid(flight) or not flight._is_down:
			break
		_run._log.say("  flight %d crashed after %.0f s" % [attempt + 1, flight.flight.seconds])
		await _me.bot.seconds(2.0)
		flight._hud.again.emit()
	return is_out.call() as bool
