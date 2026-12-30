class_name FullRunPaper
extends FullRunRoute
## Out through Checkpoint 9 in somebody else's name.

const RIGHT: Array[String] = ["paper.mott.name_2", "paper.mott.firm_1", "paper.mott.day_3"]
const PRICE: Dictionary[StringName, int] = {&"item.tape": 2, &"item.electronics": 2}
const VIAL: Dictionary[StringName, int] = {&"item.suppressant": 1}


func _init(run: FullRunMain, bot: FullRunBot) -> void:
	super(run, bot)
	id = &"route.paper"


func steps_in(region: StringName) -> Array[Array]:
	if region != &"region.brennock":
		return []
	return [["makes the papers the plan", _choose], ["pays Sayre", _pay]]


func last_steps() -> Array[Array]:
	return [
		["takes the uniform", _uniform],
		["stamps the sheet", _stamp],
		["asks Amsel for a name", _name],
		["asks Okafor for blood", _blood],
		["packs, and sets out as Robin Aldous", _pack_uniform],
		["walks out through Checkpoint 9", _walk_out],
	]


func _pay() -> bool:
	if _run._stage("paper.price") == &"ask":
		var agree: Array[String] = ["paper.price_ask.topic", "paper.price_ask.yes"]
		if not await _run._visit(FullRunMain.SAYRE, agree):
			return false
	if not await _run._gather_for_days(PRICE):
		return false
	return (
		await _run._visit(FullRunMain.SAYRE, ["paper.price_pay.topic"])
		and await _run._until_finished("paper.price")
	)


func _uniform() -> bool:
	if _run._is_finished("paper.uniform"):
		return _has_uniform() or _is_packed() or await _another()
	return await _run._steal("paper.uniform", &"find", &"heist.paper.uniform")


## Whoever loses it gets another from Doyle.
func _another() -> bool:
	if not await _run._gather({&"item.cloth": 2}):
		return false
	await _run._visit(&"npc.buffer.doyle", ["paper.spare.topic", "paper.spare.yes"])
	return _has_uniform()


func _is_packed() -> bool:
	var escape: EscapeSystem = EscapeSystem.current(_tree)
	return RouteDef.find(id).needs.any(
		func(need: RouteRequirement) -> bool:
			return need.id == &"uniform" and escape.packed(id, need) > 0
	)


func _has_uniform() -> bool:
	return (
		_me.inventory().count_of(PaperDisguise.UNIFORM) > 0
		or PaperDisguise.current(_tree).is_worn()
	)


func _cell(x: int, y: int) -> Vector2:
	return _me.location("checkpoint_9").cell_to_world(Vector2i(x, y))


## In the uniform, by day and with empty hands, as a contractor would.
func _stamp() -> bool:
	if _run._is_finished("paper.stamp"):
		return true
	if not await _run._go_home():
		return false
	if not _dress():
		return false
	_put_weapon_away()
	if not await _me.go(_cell(8, 44), 2.0) or not await _me.go(_cell(20, 44), 2.0):
		return false
	if not await _me.go(_cell(16, 56), 1.0):
		return false
	if not await _run._use_objective("paper.stamp", &"press"):
		return false
	var is_done: bool = await _run._until_finished("paper.stamp")
	await _run._go_home()
	_undress()
	return is_done


## By hand, as the player does. `PaperDisguise.dress` would hand out a new uniform.
func _dress() -> bool:
	if PaperDisguise.current(_tree).is_worn():
		return true
	var backpack: ItemGrid = _me.inventory().backpack
	for index: int in backpack.size():
		if backpack.at(index) != null and backpack.at(index).item_id == PaperDisguise.UNIFORM:
			return _me.inventory().equip(backpack, index)
	_run._log.say("has no uniform to put on", _me.player())
	return false


func _undress() -> void:
	if PaperDisguise.current(_tree).is_worn():
		_me.take_off(&"body")


func _put_weapon_away() -> void:
	var bag: InventoryComponent = _me.inventory()
	for index: int in bag.hotbar.size():
		if bag.hotbar.at(index) == null:
			bag.select(index)
			return
	if not bag.stow(bag.hotbar, bag.selected) and not bag.drop(bag.hotbar, bag.selected):
		_run._log.say("no room to put the weapon away", _me.player())


func _name() -> bool:
	return (
		_run._is_finished("paper.name")
		or (
			await _run._visit(&"npc.buffer.amsel", ["paper.name_ask.topic", "paper.name_ask.yes"])
			and await _run._until_finished("paper.name")
		)
	)


func _blood() -> bool:
	if _run._is_finished("paper.blood"):
		return true
	var answers: Array[String] = ["paper.blood_ask.topic", "paper.blood_ask.own"]
	var own: PaperBlood.Result = PaperBlood.judge(PaperBlood.load_of_player(), false, false)
	if not PaperBlood.passes(own):
		if not await _run._gather_for_days(VIAL):
			return false
		answers = ["paper.blood_ask.topic", "paper.blood_ask.pay"]
	return (
		await _run._visit(&"npc.buffer.okafor", answers)
		and await _run._until_finished("paper.blood")
	)


func _pack_uniform() -> bool:
	if not await _uniform():
		return false
	_undress()
	return await _set_out()


func _walk_out() -> bool:
	if not await _set_out():
		return false
	if GameClock.hour() > 15.0:
		await _run._night()
	if not await _me.go(_cell(4, 44), 3.0):
		return false
	if not _dress():
		return false
	_put_weapon_away()
	await _me.bot.seconds(1.0)
	var shift: PaperCheckpoint = PaperCheckpoint.current(_tree)
	if shift.stage() != &"gate" or not await _me.bot.use(shift.cast[PaperCheckpoint.MOTT], 25.0):
		return _is_stopped("gate")
	await _me.say(RIGHT, [])
	# Whoever stops to look out for enemies here looks like one.
	var watch: Callable = _me.bot.interrupted
	_me.bot.interrupted = Callable()
	var is_through: bool = await _cross(shift)
	_me.bot.interrupted = watch
	return is_through


func _cross(shift: PaperCheckpoint) -> bool:
	await _me.bot.go_to(_cell(22, 33), 16.0, 25.0)
	for _step: int in 300:
		if shift.stage() != &"line":
			break
		if _me.here_now().distance_to(shift.own_place()) > 20.0:
			await _me.bot.go_to(shift.own_place(), 8.0, 10.0)
		_me.bot.aim_at(_me.here_now() + Vector2(0, -400))
		await _me.bot.seconds(0.5)
	_me.bot.stop_aiming()
	if shift.stage() != &"blood":
		return _is_stopped("line")
	if not await _me.bot.use(shift.cast[PaperCheckpoint.ILVES], 25.0):
		return _is_stopped("blood test")
	await _me.say(["paper.ilves.swap"], [])
	await _me.bot.go_to(_cell(22, 33), 16.0, 30.0)
	await _me.bot.go_to(_cell(34, 40), 32.0, 30.0)
	return await _is_out() or _is_stopped("inner gate")


func _is_stopped(where: String) -> bool:
	var disguise: PaperDisguise = PaperDisguise.current(_tree)
	(
		_run
		. _log
		. say(
			(
				"  stopped at the %s, %s: stage %s, suspicion %.2f, fault %s"
				% [
					where,
					_me.describe(_me.here_now()),
					PaperCheckpoint.current(_tree).stage(),
					disguise.suspicion,
					disguise.fault,
				]
			),
			_me.player()
		)
	)
	return false
