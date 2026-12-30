class_name FullRunMain
extends FullRunRegion
## Acts 2 and 3 of the main story on foot: what the bot does in each region, in order. Each
## route adds its own steps where a person would take them along.

const OSEI: StringName = &"npc.main.osei"
const TRAN: StringName = &"npc.main.tran"
const SAYRE: StringName = &"npc.main.sayre"
const BRANDT: StringName = &"npc.main.brandt"
const KOWAL: StringName = &"npc.main.kowal"
const AUREL: StringName = &"npc.main.aurel"
const SOLVAY: StringName = &"npc.main.solvay"
const FUEL_TOLL: Dictionary[StringName, int] = {&"item.fuel": 3}

var _route: FullRunRoute = null


## The steps after Act 1. `done` is the name of the checkpoint that the run was loaded from.
func play_on(route: FullRunRoute, done: String = "") -> void:
	_route = route
	await settle_in()
	var parts: Dictionary[String, Array] = {
		"act1": _brennock(),
		"brennock": _stacks(),
		"stacks": _coldwater(),
		"coldwater": _buffer(),
		"buffer": route.last_steps(),
	}
	var is_due: bool = done == ""
	# Saves from the last step, such as "ready", have only that left.
	var is_last: bool = done != "" and not parts.has(done)
	for part: String in parts:
		is_due = is_due or part == done or is_last
		if is_last and part != "buffer":
			continue
		if not is_due:
			continue
		for step: Array in parts[part]:
			if _me.is_over() or not await _do(step[0] as String, step[1] as Callable):
				_finish()
				return
			if note_checkpoint.is_valid() and not _me.is_over():
				note_checkpoint.call(part + "-last")
	_finish()


## A long session: searches, travels up and down the state, and sleeps, until a day has come.
func wander(until_day: int) -> void:
	await settle_in()
	var is_going_out: bool = false
	while GameClock.day() < until_day and _log.problem == "" and not _me.is_over():
		_me.has_died = false
		await _me.fetch_backpack()
		_seen.clear()
		await _restock(99, 0, PLACES_A_DAY)
		var at: int = WAY.find(_here())
		if at == 0 or at == WAY.size() - 1:
			is_going_out = at == 0
		if not await _travel_to(WAY[at + (1 if is_going_out else -1)]):
			_log.say("could not leave %s" % _here(), _me.player())
		await _night()
	_log.close_day(GameClock.day(), _me.player() if not _me.is_over() else null)


func _finish() -> void:
	_log.close_day(GameClock.day(), _me.player() if not _me.is_over() else null)
	if _log.problem == "" and not GameFlow.state == GameFlow.State.ENDING:
		_log.fail("the run did not end")


## A step of the last part may end the run, and then there is no player any more.
func _do(what: String, step: Callable) -> bool:
	if _me.is_over():
		return true
	var from_there: Callable = func() -> bool:
		if _go_back_to != &"":
			if not await _travel_to(_go_back_to):
				return false
			_go_back_to = &""
		return await step.call() as bool
	return await super(what, from_there) or GameFlow.state == GameFlow.State.ENDING


func _brennock() -> Array[Array]:
	var steps: Array[Array] = [
		["claims a home in Brennock", _settle_home],
		["finds the terminal and Osei", _terminal],
		["takes the flight recorder", _recorder],
		["learns of Cauterize", _date],
		["hears of the ways out", _ways],
	]
	steps.append_array(_route.steps_in(&"region.brennock"))
	(
		steps
		. append_array(
			(
				[
					["powers the tunnel", _tunnel],
					["goes to The Stacks", _travel_to.bind(&"region.stacks")],
					["keeps a save", _checkpoint.bind("brennock")],
				]
				as Array[Array]
			)
		)
	)
	return steps


func _stacks() -> Array[Array]:
	var steps: Array[Array] = [
		["claims a home in The Stacks", _settle_home],
		["pays the toll", _toll],
		["searches the campus", _campus],
		["drains the fuel train", _fuel_train],
	]
	steps.append_array(_route.steps_in(&"region.stacks"))
	(
		steps
		. append_array(
			(
				[
					["opens the lock gate", _lock_gate],
					["goes to Coldwater", _travel_to.bind(&"region.coldwater")],
					["keeps a save", _checkpoint.bind("stacks")],
				]
				as Array[Array]
			)
		)
	)
	return steps


func _coldwater() -> Array[Array]:
	var steps: Array[Array] = [
		["claims a home in Coldwater", _settle_home],
		["meets Ruth Lindqvist", _lindqvist],
		["speaks with Mother Aurel", _aurel],
		["records Solvay", _solvay],
	]
	steps.append_array(_route.steps_in(&"region.coldwater"))
	(
		steps
		. append_array(
			(
				[
					["opens the logging road", _logging_road],
					["goes to the Buffer", _travel_to.bind(&"region.buffer")],
					["keeps a save", _checkpoint.bind("coldwater")],
				]
				as Array[Array]
			)
		)
	)
	return steps


func _buffer() -> Array[Array]:
	var steps: Array[Array] = [
		["meets Hale", _hale],
		["claims a home in the Buffer", _settle_home],
		["meets Captain Reyes", _reyes],
		["finds Wren and the beacon", _wren],
	]
	steps.append_array(_route.steps_in(&"region.buffer"))
	steps.append(["keeps a save", _checkpoint.bind("buffer")])
	return steps


# --- Brennock


func _terminal() -> bool:
	if _stage("main.terminal") == &"hall":
		if not await _reach(_marker(&"marker", "id", &"brennock.terminal.hall")):
			return false
		await _until_stage("main.terminal", "meet")
	return await _visit(OSEI) and await _until_finished("main.terminal")


func _recorder() -> bool:
	if _stage("main.rooftops") == &"way" and not await _visit(TRAN):
		return false
	if not _is_finished("main.rooftops") and not await _use_place(&"brennock.crash.recorder"):
		return false
	return await _until_finished("main.rooftops") and await _come_down()


func _date() -> bool:
	if _stage("main.date") == &"play":
		var answers: Array[String] = ["main.wren_date.b_c1", "main.wren_date.knew_c1"]
		if not await _call(answers):
			return false
	return await _visit(OSEI, ["main.osei_date.a_c1"]) and await _until_finished("main.date")


func _ways() -> bool:
	if _stage("main.ways") == &"ask":
		if not await _visit(SAYRE) or not await _visit(TRAN):
			return false
		await _until_stage("main.ways", "proof")
	return await _visit(OSEI) and await _until_finished("main.ways")


func _tunnel() -> bool:
	if _is_finished("main.tunnel"):
		return true
	return await _use_place(&"brennock.tunnel.switch") and await _until_finished("main.tunnel")


# --- The Stacks


func _toll() -> bool:
	if _stage("main.toll") == &"dock":
		if not await _reach(_marker(&"marker", "id", &"stacks.dock.hall")):
			return false
		await _until_stage("main.toll", "brandt")
	if _stage("main.toll") == &"brandt" and not await _visit(BRANDT):
		return false
	if _stage("main.toll") == &"pay":
		# Whoever has no fuel owes him a favour. That is not a dead end.
		await _gather(FUEL_TOLL)
		if not await _visit(BRANDT, ["main.brandt_pay.a_c1"]):
			return false
	if _stage("main.toll") == &"hear" and not await _visit(BRANDT):
		return false
	return await _until_finished("main.toll")


func _campus() -> bool:
	if _stage("main.campus") == &"search":
		for objective: StringName in [&"archive", &"lab"]:
			if not _quests.is_objective_done(&"quest.main.campus", objective):
				if not await _use_objective("main.campus", objective):
					return false
		await _until_stage("main.campus", "call")
	return (
		_is_finished("main.campus")
		or await _call(["main.wren_count.ew_c2"]) and await _until_finished("main.campus")
	)


func _fuel_train() -> bool:
	if _stage("main.fuel") == &"ask" and not await _visit(KOWAL):
		return false
	if _stage("main.fuel") == &"drain" and not await _use_objective("main.fuel", &"valve"):
		return false
	return await _visit(KOWAL) and await _until_finished("main.fuel")


func _lock_gate() -> bool:
	if _is_finished("main.north"):
		return true
	if _stage("main.north") == &"wheel" and not await _visit(BRANDT):
		return false
	return await _use_place(&"stacks.crossing.gate") and await _until_finished("main.north")


# --- Coldwater Valley


func _lindqvist() -> bool:
	return (
		_is_finished("main.valley")
		or await _visit(&"npc.main.lindqvist") and await _until_finished("main.valley")
	)


func _aurel() -> bool:
	return (
		_is_finished("main.choir")
		or (
			await _visit(AUREL, ["main.aurel_first.solvay_c2"])
			and await _until_finished("main.choir")
		)
	)


func _solvay() -> bool:
	if _stage("main.doctor") == &"talk" and not await _visit(SOLVAY):
		return false
	if _stage("main.doctor") == &"notes" and not await _use_objective("main.doctor", &"notes"):
		return false
	return (
		_is_finished("main.doctor")
		or await _visit(SOLVAY, ["main.solvay_tape.a_c1"]) and await _until_finished("main.doctor")
	)


func _logging_road() -> bool:
	if _is_finished("main.road"):
		return true
	if _stage("main.road") == &"call" and not await _call([]):
		return false
	return await _use_place(&"coldwater.crossing.gate") and await _until_finished("main.road")


# --- The Buffer


func _hale() -> bool:
	return (
		_stage("main.line") != &"hale"
		or await _visit(&"npc.main.hale") and await _until_stage("main.line", "reyes")
	)


func _reyes() -> bool:
	return (
		_is_finished("main.line")
		or (
			await _visit(&"npc.main.reyes", ["main.reyes_first.b_c1"])
			and await _until_finished("main.line")
		)
	)


func _wren() -> bool:
	if _stage("main.wren") == &"meet":
		if not await _visit(&"npc.main.wren", ["main.wren_face.why_c1"]):
			return false
		await _until_stage("main.wren", "beacon")
	return (
		_is_finished("main.wren")
		or await _use_place(&"buffer.relay.beacon") and await _until_finished("main.wren")
	)
