class_name FullRunUnder
extends FullRunRoute
## Below the Line, through the No. 6 mine.

const RUTH: StringName = &"npc.main.lindqvist"
const PIKE: StringName = &"npc.buffer.pike"
const MINE: StringName = &"den.coldwater.mine"
const CAPS: Dictionary[StringName, int] = {&"item.electronics": 2, &"item.battery": 1}
const CAP: StringName = &"item.blasting_cap"
const CHARGE: StringName = &"item.blasting_charge"
const CHARGES: int = 3
const POWDER: Dictionary[StringName, int] = {&"item.chemicals": 9, &"item.tape": 3}
const AIR: Dictionary[StringName, int] = {&"item.respirator": 1, &"item.respirator_filter": 3}
const FUEL: Dictionary[StringName, int] = {&"item.fuel": 2}


func _init(run: FullRunMain, bot: FullRunBot) -> void:
	super(run, bot)
	id = &"route.under"
	# Rare things are kept from the first day on, as anybody would who knows the plan.
	_me.wanted.merge(POWDER)
	_me.wanted.merge(AIR)
	_me.wanted[CAP] = CHARGES


func steps_in(region: StringName) -> Array[Array]:
	if region == &"region.coldwater":
		return [
			["makes the mine the plan", _choose],
			["asks Ruth for the survey", _ask_ruth],
			["digs up the last sheet", _sheet],
			["brings Ruth the sheet", _bring],
		]
	if region == &"region.buffer":
		return [["has Pike make the caps", _caps]]
	return []


func last_steps() -> Array[Array]:
	return [
		["goes back to Coldwater", _go_to(&"region.coldwater")],
		["finds the powder", _powder],
		["makes three charges", _charges],
		["finds a respirator and filters", _air],
		["silences the Deep Choir", _den],
		["starts the dynamo", _lamps],
		["goes below the Line", _below],
	]


func _ask_ruth() -> bool:
	return (
		_run._stage("under.survey") != &"ask"
		or (
			await _run._visit(RUTH, ["under.ruth_ask.topic", "under.ruth_ask.yes"])
			and await _run._until_stage("under.survey", "sheet")
		)
	)


func _sheet() -> bool:
	return (
		_run._stage("under.survey") not in [&"sheet", &"away"]
		or await _run._steal("under.survey", &"sheet", &"heist.under.sheet")
	)


func _bring() -> bool:
	return (
		_has(&"under.map")
		or (
			await _run._visit(RUTH, ["under.ruth_back.topic", "under.ruth_back.yes"])
			and await _run._until_finished("under.survey")
		)
	)


func _caps() -> bool:
	if _run._stage("under.charges") == &"pike":
		if not await _run._visit(PIKE, ["under.pike_ask.topic", "under.pike_ask.yes"]):
			return false
	if _run._stage("under.charges") != &"parts":
		return true
	return (
		await _run._gather_for_days(CAPS)
		and await _run._visit(PIKE, ["under.pike_parts.topic", "under.pike_parts.give"])
		and await _run._until_stage("under.charges", "pack")
	)


func _is_packed(need: StringName) -> bool:
	return _run._escape().is_met(id, RouteDef.find(id).need(need))


func _powder() -> bool:
	return (
		_is_packed(&"charges")
		or _me.inventory().count_of(CHARGE) >= CHARGES
		or await _run._gather_for_days(POWDER)
	)


func _charges() -> bool:
	if _is_packed(&"charges"):
		return true
	if _me.inventory().count_of(&"item.blasting_charge") < 3:
		if not await _more_caps(_left_to_make()):
			return false
		if not await _run._craft_at_home(&"recipe.blasting_charge", _left_to_make()):
			return false
	return await _run._pack_bag(id) and _is_packed(&"charges")


func _left_to_make() -> int:
	return CHARGES - _me.inventory().count_of(CHARGE)


## A death may have taken them. Pike makes others, one for each piece of electronics.
func _more_caps(wanted: int) -> bool:
	var lacking: int = wanted - _me.inventory().count_of(CAP)
	if lacking <= 0:
		return true
	if not await _run._gather_for_days(
		{&"item.electronics": lacking} as Dictionary[StringName, int]
	):
		return false
	if not await _run._travel_to(&"region.buffer"):
		return false
	for _cap: int in lacking:
		if not await _run._visit(PIKE, ["under.pike_more.topic", "under.pike_more.give"]):
			return false
	return _me.inventory().count_of(CAP) >= wanted and await _run._travel_to(&"region.coldwater")


func _air() -> bool:
	if _is_packed(&"mask") and _is_packed(&"filters"):
		return true
	if not await _run._gather_for_days(AIR):
		return false
	if _me.inventory().count_of(&"item.respirator") == 0:
		_me.take_off(&"head")
	return await _run._pack_bag(id)


func _den() -> bool:
	var system: DenSystem = DenSystem.current(_tree)
	if system.state_of(MINE).is_cleared:
		return true
	if (
		not await _run._prepare()
		or not await _run._go_to_place("mine")
		or not await _run._enter_den("mine")
	):
		return false
	var choir: Infected = null
	for node: Node in _tree.get_nodes_in_group(Groups.INFECTED):
		if (node as Infected).def_id == &"enemy.deep_choir":
			choir = node as Infected
	if choir == null:
		_run._log.fail("the Deep Choir is not at home", _me.player())
		return false
	_me.hold_best_weapon()
	await DeepChoirTactics.new(_me.bot, system, choir).run(400.0)
	if not await _me.cope():
		return false
	await _me.bot.seconds(1.0)
	var has_won: bool = system.state_of(MINE).is_cleared
	return await _run._leave_den() and has_won


func _lamps() -> bool:
	if _has(&"under.lamps"):
		return true
	return (
		await _run._gather_for_days(FUEL)
		and await _run._until_stage("under.lamps", "dynamo")
		and await _run._use_objective("under.lamps", &"dynamo")
		and await _run._until_finished("under.lamps")
	)


func _below() -> bool:
	if not await _set_out():
		return false
	if not await _run._reach(_run._marker(&"marker", "id", &"coldwater.mine.gate"), 3.0):
		return false
	var gate: Node2D = _me.nearest("UnderEntrance", 12.0)
	if gate == null or not await _me.use(gate):
		return false
	await _me.bot.seconds(1.5)
	_run._checkpoint("below")
	_me.hold_best_weapon()
	var runner: UnderRunner = UnderRunner.new(_me.bot)
	for number: int in [1, 2, 3]:
		var is_open: bool = await runner.fight_open(number)
		_run._log.say("  fall %d is open: %s" % [number, is_open], _me.player())
		if not is_open:
			_me.bot.interrupted = _me.has_to_react
			await _me.cope()
			return false
	var seconds: float = await runner.run_for_it()
	_run._log.say("  ran for %.1f seconds" % seconds)
	_me.bot.interrupted = _me.has_to_react
	return await _is_out()
