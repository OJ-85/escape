class_name FullRunSignal
extends FullRunRoute
## Telling the world, from the mast in Brennock.

const PARTS: Dictionary[StringName, int] = {&"item.electronics": 4}
const FUEL: Dictionary[StringName, int] = {&"item.fuel": 2}
## For the generator in the longest night.
const NIGHT_FUEL: Dictionary[StringName, int] = {&"item.fuel": 2}
const ENOUGH_L: float = 12.0
## For the siege. Looking for them for a few days also turns up a gun and medicine.
const DEFENCE: Dictionary[StringName, int] = {&"item.shells": 16, &"item.wood": 16}
const DAYS_TO_PREPARE: int = 4
const MAST: String = "signal.mast"


func _init(run: FullRunMain, bot: FullRunBot) -> void:
	super(run, bot)
	id = &"route.signal"


func steps_in(region: StringName) -> Array[Array]:
	if region != &"region.brennock":
		return []
	return [["makes the mast the plan", _choose], ["looks at the transmitter", _look]]


func last_steps() -> Array[Array]:
	return [
		["goes back to Brennock", _go_to(&"region.brennock")],
		["takes the valve", _valve],
		["returns to Brennock with it", _go_to(&"region.brennock")],
		["mends the transmitter", _mend],
		["brings power to the mast", _power],
		["clamps the feed line", _feed],
		["calls Wren", _call_wren],
		["asks Osei for help", _ask_osei],
		["boards up the mast", _board_up],
		["goes on the air", _broadcast],
	]


func _look() -> bool:
	return (
		_run._stage(MAST) != &"look"
		or await _run._use_objective(MAST, &"look") and await _run._until_stage(MAST, "valve")
	)


func _valve() -> bool:
	if _run._stage(MAST) not in [&"valve", &"away"]:
		return true
	if _run._stage(MAST) == &"valve":
		if not await _run._travel_to(_run._region_of(MAST, &"xray")):
			return false
	return await _run._steal(MAST, &"xray", &"heist.signal.valve")


func _mend() -> bool:
	if _run._stage(MAST) in [&"parts", &"fit"]:
		if not await _run._gather_for_days(PARTS):
			return false
		await _run._until_stage(MAST, "fit")
		return await _run._use_objective(MAST, &"fit") and await _run._until_left(MAST, "fit")
	return true


func _power() -> bool:
	if _run._stage(MAST) in [&"fuel", &"power"]:
		if not await _run._gather_for_days(FUEL):
			return false
		await _run._until_stage(MAST, "power")
		return await _run._use_objective(MAST, &"power") and await _run._until_left(MAST, "power")
	return true


func _feed() -> bool:
	return (
		_run._stage(MAST) != &"feed"
		or (
			await _run._use_objective(MAST, &"feed")
			and await _run._until_left(MAST, "feed")
			and await _run._come_down()
		)
	)


func _call_wren() -> bool:
	return _run._is_finished(MAST) or await _run._call([]) and await _run._until_finished(MAST)


func _ask_osei() -> bool:
	return (
		_has(&"signal.osei")
		or await _run._visit(FullRunMain.OSEI, ["signal.osei.topic", "signal.osei.a_c1"])
	)


## Rounds and boards for the longest night, as far as a few days of searching go.
func _board_up() -> bool:
	await _run._gather_for_days(DEFENCE, DAYS_TO_PREPARE)
	return await _set_out()


## Fills the tank as far as the cans go, and switches it on. What is left of the fuel that brought
## the mast to life does not last until the night.
func _start_generator(system: SignalSystem) -> bool:
	if system.has_power() and system.mast.home().power.fuel_l > ENOUGH_L:
		return true
	if not await _run._gather_for_days(NIGHT_FUEL):
		return false
	var at: MapMarker = _run._marker(&"marker", "id", &"brennock.mast.generator")
	if not await _run._reach(at):
		return false
	var generator: HideoutGenerator = _me.nearest("HideoutGenerator", 5.0) as HideoutGenerator
	while generator._can_refuel(_me.player()):
		generator.refuel(_me.player())
		await _me.bot.seconds(2.0)
	if not system.has_power():
		generator.switch()
	_run._log.say("  the generator has %.1f l" % system.mast.home().power.fuel_l, _me.player())
	return system.has_power()


func _broadcast() -> bool:
	if not await _set_out():
		return false
	var system: SignalSystem = SignalSystem.current(_tree)
	if not await _start_generator(system):
		return false
	var panel: MapMarker = _run._marker(&"marker", "id", &"brennock.mast.transmitter")
	if not await _run._reach(panel):
		return false
	# Kept until now, for exactly this.
	_me.wanted.erase(&"item.wood")
	await _run._board_house(system.mast.area.id)
	while GameClock.phase() != &"night":
		if not await _me.cope():
			return false
		await _me.bot.seconds(1.0)
	if not await _run._reach(panel):
		return false
	await _me.bot.use(SignalTransmitter.current(_tree), 8.0)
	if not system.is_siege():
		_run._log.say("  not on the air: %s" % system.start_problem(), _me.player())
		return false
	_run._checkpoint("on_the_air")
	var defender: SignalDefender = FullRunMastGuard.new(_me, system)
	var has_held: bool = await defender.run()
	_run._log.say("  %s" % defender.report())
	_me.bot.interrupted = _me.has_to_react
	if not has_held:
		await _me.cope()
		return false
	await _run._call([], "tv_mast")
	return await _is_out()
