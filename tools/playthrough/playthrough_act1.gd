class_name PlaythroughAct1
extends PlaythroughTown
## What the bot wants from Act 1, in order. Each step is tried again after a death. The bot
## goes home before dark, whatever is left to do, and lives through the night there.

const PRUITT: StringName = &"npc.millrace.pruitt"
const MARSH_CELL: Vector2i = Vector2i(43, 22)
## Tries before a step counts as something nobody can get past.
const MOST_TRIES: int = 6

const NEXT_REGION: StringName = &"region.brennock"

var last_day: int = 6

## The day on which the bot last went out for supplies.
var _last_restock: int = 0


func play() -> void:
	_quests = QuestLog.current(_tree)
	await _me.calm_navigation()
	_log.say("starts at %s" % _me.describe(_me.here_now()), _me.player())
	var steps: Array[Array] = [
		["answers the radio", _answer_radio],
		["takes the torch", _take_torch],
		["claims the firehouse", _claim_home],
		["lives through the first night", _first_night],
		["meets the people in the church", _meet_holdouts],
		["mends the relay on the tower", _mend_relay],
		["puts the first pin on the board", _open_board],
		["asks Calloway about the key", _ask_calloway],
		["finds the letters", _letters],
		["feeds the church", _feed],
		["breaks the den below the clinic", _break_clinic],
		["claims the radio shop", _claim_shop],
		["finds Marsh on the school roof", _find_marsh],
		["beats the Den Mother", _beat_mother],
		["waits for the sixth morning", _wait_for_sixth],
		["opens the bridge", _open_bridge],
	]
	for step: Array in steps:
		if not await _do(step[0] as String, step[1] as Callable):
			break
	_log.close_day(GameClock.day(), _me.player() if not _me.is_over() else null)
	if _log.problem == "" and not _has_crossed():
		_log.fail("the act did not end")


## Repeats a step until it is done. Between tries there may be a night or a death.
func _do(what: String, step: Callable) -> bool:
	for _try: int in MOST_TRIES:
		if GameClock.hour() >= GO_HOME_HOUR or GameClock.hour() < MORNING_HOUR:
			await _night()
		_me.has_died = false
		await _me.fetch_backpack()
		if _me.has_died:
			continue
		if _me.health_share() < 0.8 and GameClock.day() > 1:
			await _recover()
			if _is_late():
				await _night()
		if GameClock.day() > 1 and GameClock.day() != _last_restock:
			_last_restock = GameClock.day()
			await _restock(WANTED_MEDICINE, WANTED_WOOD, SEARCHES_A_DAY)
		if await step.call() as bool:
			_log.say("DONE  %s" % what, _me.player() if not _me.is_over() else null)
			return true
		if _log.problem != "" or _me.is_over():
			return false
		_log.say("again: %s" % what, _me.player())
	_log.fail("gave up: %s" % what, _me.player())
	return false


# --- The steps


func _answer_radio() -> bool:
	await _me.loot(6, 10.0)
	return await _call_wren(
		[
			"act1.wren_first.a_c1",
			"act1.wren_first.more_c3",
			"act1.wren_first.out_c1",
			"act1.wren_first.where_c1"
		]
	)


func _take_torch() -> bool:
	await _me.loot(12, 24.0)
	return _is_done("band") or _quests.stage_of(&"quest.act1.band") == &"walk"


func _claim_home() -> bool:
	return await _claim(base)


## A day to search the houses near home, and then the night.
func _first_night() -> bool:
	for place: String in ["house_alder", "house_birch", "gas_station", "strip_mall", "duplex"]:
		if _has_had_enough():
			break
		await _search_place(place)
	await _night()
	# The night in which the player died for the first time has to be lived through again.
	return _has_begun("hall")


func _meet_holdouts() -> bool:
	if not await _go_to_church():
		return false
	for person: StringName in [PRUITT, &"npc.act1.calloway", &"npc.act1.dunn"]:
		if not await _talk(person, []):
			return false
	return await _wait_done("hall")


func _mend_relay() -> bool:
	if not await _climb("water_tower"):
		return false
	var relay: Node2D = _place(&"millrace.tower.top")
	if not await _me.use(relay):
		return false
	await _come_down()
	return await _wait_stage("tower", "call")


func _open_board() -> bool:
	if not await _go_home():
		return false
	if _quests.stage_of(&"quest.act1.tower") == &"call":
		if not await _call_wren(["act1.wren_board.a_c3", "act1.wren_board.first_c1"]):
			return false
	if not await _me.use(_me.nearest("EscapeBoard")):
		return false
	EscapeBoardLayer.current(_tree).screen.close()
	return await _wait_done("tower")


func _ask_calloway() -> bool:
	if not await _go_to_church():
		return false
	if _quests.stage_of(&"quest.act1.gym") != &"trail":
		return true
	return await _talk(&"npc.act1.calloway", ["act1.calloway_key.a_c1"])


func _letters() -> bool:
	if not _has_begun("job_letters"):
		if not await _go_to_church():
			return false
		var answers: Array[String] = ["act1.job_letters.topic", "act1.job_letters.a_c1"]
		if not await _talk(&"npc.act1.calloway", answers):
			return false
	if _me.inventory().count_of(&"item.courier_bag") == 0:
		if not await _go_to_place("station"):
			return false
		if not await _me.use(_place(&"millrace.station.bag")):
			return false
		await _me.loot(4)
	if not await _go_to_church() or not await _talk(&"npc.act1.calloway", []):
		return false
	return await _wait_done("job_letters")


func _feed() -> bool:
	for place: String in ["strip_mall", "diner", "house_alder", "house_birch", "duplex"]:
		if _me.inventory().count_of(&"item.canned_food") >= 4 or _has_had_enough():
			break
		if not await _search_place(place):
			return false
	if _me.inventory().count_of(&"item.canned_food") < 4:
		_log.say("found too little food for the church", _me.player())
		return true
	if not await _go_to_church():
		return false
	if not _has_begun("job_food"):
		if not await _talk(PRUITT, ["act1.job_food.topic", "act1.job_food.a_c1"]):
			return false
	if not _is_done("job_food") and not await _talk(PRUITT, []):
		return false
	return await _wait_done("job_food")


func _break_clinic() -> bool:
	if not _has_begun("job_clinic"):
		if not await _go_to_church():
			return false
		var answers: Array[String] = ["act1.job_clinic.topic", "act1.job_clinic.a_c1"]
		if not await _talk(&"npc.act1.haddad", answers):
			return false
	if not _den_state(CLINIC).is_cleared:
		if not await _prepare() or not await _go_to_place("clinic"):
			return false
		await _me.heal(0.9)
		if not await _enter_den("clinic") or not await _cut_heart():
			return false
	if not await _go_to_church() or not await _talk(&"npc.act1.haddad", []):
		return false
	return await _wait_done("job_clinic")


func _claim_shop() -> bool:
	if not _has_begun("job_shop"):
		if not await _go_to_church():
			return false
		if not await _talk(&"npc.act1.dunn", ["act1.job_shop.topic", "act1.job_shop.a_c1"]):
			return false
	if not await _claim("radio_shop"):
		return false
	if not await _go_to_church() or not await _talk(&"npc.act1.dunn", []):
		return false
	return await _wait_done("job_shop")


func _find_marsh() -> bool:
	if not await _climb("school"):
		return false
	# People further away than the loaded part of the map are not there yet.
	if not await _me.go(_me.location("school").cell_to_world(MARSH_CELL), 2.0):
		return false
	var answers: Array[String] = ["act1.marsh.hub_c1", "act1.marsh.hub_c2"]
	if not await _talk(&"npc.act1.marsh", answers):
		return false
	await _come_down()
	return await _wait_stage("gym", "den")


func _beat_mother() -> bool:
	if not _den_state(SCHOOL).is_cleared:
		if (
			not await _prepare()
			or not await _go_to_place("school")
			or not await _enter_den("school")
		):
			return false
		if not await _fight_mother():
			return false
	return await _wait_done("gym")


func _wait_for_sixth() -> bool:
	while GameClock.day() < last_day and _log.problem == "":
		if GameClock.hour() < GO_HOME_HOUR and GameClock.hour() >= MORNING_HOUR:
			for place: String in ["pharmacy", "gas_station", "house_cedar", "auto_shop", "park"]:
				if place not in _searched and not _has_had_enough():
					await _search_place(place)
		await _night()
	return GameClock.day() >= last_day


## The act is over when the player stands on the other side, in the next region.
func _open_bridge() -> bool:
	if not _is_done("bridge"):
		if not await _wait_stage("bridge", "gate"):
			return false
		var gate: Vector2 = Vector2.INF
		for marker: MapMarker in _me.location("river_bridge").markers(StorySpot.MARKER):
			if marker.text("id") == "millrace.bridge.gate":
				gate = marker.global_position()
		if not await _me.go(gate, 3.0) or not await _me.use(_place(&"millrace.bridge.gate")):
			return false
		var is_open: Callable = func() -> bool: return _is_done("bridge")
		if not await _me.bot.wait_until(is_open, 150.0):
			return false
	# A death at the bridge ends the wait elsewhere, and it is open by the next morning.
	var bridge: MapMarker = _me.location("river_bridge").markers(&"crossing")[0]
	if not await _me.go(bridge.global_position(), 3.0):
		return false
	var way_out: Node2D = _me.nearest("RegionCrossing")
	if way_out == null or not await _me.use(way_out):
		return false
	return await _me.bot.wait_until(_has_crossed, 30.0)


func _has_crossed() -> bool:
	return (
		RegionService.current().region_id == NEXT_REGION
		and GameFlow.state == GameFlow.State.PLAYING
		and is_instance_valid(_me.player())
	)
