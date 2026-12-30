class_name FullRunRiver
extends FullRunRoute
## Down the river with Magda, on a night of storm.

const TAM: StringName = &"npc.stacks.tam"
const RUIZ: StringName = &"npc.stacks.ruiz"
const BOAT: StringName = &"stacks.dock.boat"
const PARTS: Dictionary[StringName, int] = {
	&"item.scrap": 6, &"item.electronics": 2, &"item.tape": 2
}
const FUEL: Dictionary[StringName, int] = {&"item.fuel": 4}


func _init(run: FullRunMain, bot: FullRunBot) -> void:
	super(run, bot)
	id = &"route.river"


func steps_in(region: StringName) -> Array[Array]:
	if region != &"region.stacks":
		return []
	return [
		["makes the river the plan", _choose],
		["wins the trust of the Ferrymen", _trust],
		["buys a seat", _seat],
		["brings Magda her parts", _parts],
		["steals the gearbox", _gearbox],
		["fits the engine", _fit],
	]


func last_steps() -> Array[Array]:
	return [
		["goes back to The Stacks", _go_to(&"region.stacks")],
		["tries the boat", _trial],
		["asks Tam for the weather", _weather],
		["finds four cans of fuel", _fuel],
		["waits for a storm", _storm],
		["runs the river", _sail],
	]


## The jobs of the dock, until the Ferrymen sell to the player.
func _trust() -> bool:
	if _is_trusted():
		return true
	for job: Array in [
		[RUIZ, "job_manifest", &"paper_it"],
		[TAM, "job_beacon", &"lamp_it"],
	]:
		var quest: String = "stacks." + (job[1] as String)
		if _run._is_finished(quest) or _is_trusted():
			continue
		if _run._stage(quest) == &"":
			var begin: Array[String] = ["stacks.%s.topic" % job[1], "stacks.%s.a_c1" % job[1]]
			if not await _run._visit(job[0] as StringName, begin):
				return false
		if _run._stage(quest) != &"tell":
			if not await _run._use_objective(quest, job[2] as StringName):
				return false
		if not await _run._visit(job[0] as StringName):
			return false
	return _is_trusted() or await _bring_fuel()


## Two jobs are not enough for somebody who gave the Ferrymen a wrong answer on the way.
func _bring_fuel() -> bool:
	var quest: String = "stacks.job_fuel"
	if _run._stage(quest) == &"":
		var begin: Array[String] = ["stacks.job_fuel.topic", "stacks.job_fuel.a_c1"]
		if not await _run._visit(RUIZ, begin):
			return false
	if not await _run._gather_for_days({&"item.fuel": 4}) or not await _run._visit(RUIZ):
		return false
	return _is_trusted()


func _is_trusted() -> bool:
	return Factions.current(_tree).is_at_least(&"faction.ferrymen", &"trusted")


func _seat() -> bool:
	for _word: int in 3:
		if _has(&"river.seat"):
			return true
		if not await _run._visit(FullRunMain.BRANDT, ["river.brandt_terms.a_c1"]):
			return false
	return _has(&"river.seat")


func _parts() -> bool:
	if _run._stage("river.engine") == &"ask" and not await _run._visit(FullRunMain.KOWAL):
		return false
	if _run._stage("river.engine") != &"parts":
		return _run._stage("river.engine") != &""
	return (
		await _run._gather_for_days(PARTS)
		and await _run._visit(FullRunMain.KOWAL)
		and await _run._until_stage("river.engine", "take")
	)


func _gearbox() -> bool:
	return (
		_run._stage("river.engine") == &"fit"
		or _has(&"river.engine")
		or await _run._steal("river.engine", &"take", &"heist.river.gearbox")
	)


func _fit() -> bool:
	return (
		_has(&"river.engine")
		or (
			await _run._use_objective("river.engine", &"fit")
			and await _run._until_finished("river.engine")
		)
	)


func _trial() -> bool:
	if _run._is_finished("river.trial"):
		return true
	if _run._stage("river.trial") != &"tell":
		if not await _run._use_place(BOAT):
			return false
		await _me.bot.seconds(0.5)
		if not await RiverPilot.new(_tree).follow(RiverPilot.BUOYS, 90.0):
			return false
		await _me.bot.seconds(3.0)
	return await _run._visit(FullRunMain.KOWAL) and await _run._until_finished("river.trial")


func _weather() -> bool:
	return (
		_run._is_finished("river.dark")
		or await _run._visit(TAM) and await _run._until_finished("river.dark")
	)


func _fuel() -> bool:
	var need: RouteRequirement = RouteDef.find(id).need(&"fuel")
	return (
		_run._escape().is_met(id, need)
		or await _run._gather_for_days(FUEL) and await _run._pack_bag(id)
	)


## At home, until a stormy evening comes.
func _storm() -> bool:
	for _day: int in 9:
		if RiverStorms.days_until(GameClock.day()) == 0 and GameClock.hour() < 21.0:
			return true
		await _run._night()
	return false


func _sail() -> bool:
	# Whoever was too hurt to go sleeps through the storm, and waits for the next.
	if not await _storm() or not await _set_out():
		return false
	var pier: MapMarker = _run._marker(&"marker", "id", BOAT)
	if not await _run._reach(pier, 4.0):
		return false
	while _finale_stage() == &"night":
		if not await _me.cope():
			return false
		await _me.bot.seconds(1.0)
	if not await _run._use_place(BOAT):
		return false
	_run._checkpoint("on_the_river")
	await _me.bot.seconds(0.5)
	await RiverPilot.new(_tree).follow(RiverPilot.SOUTH, 300.0)
	return await _is_out()
