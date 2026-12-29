class_name EscapeSystem
extends Node
## The ways out of Calder: which are known, which one is the plan, what is packed for it, and
## when time runs out. A world system. See docs/features/escape.md.
##
## The states of a route, in order: hidden, known, chosen, ready, underway and done. A route
## can also be closed, for as long as the story does not allow it.

const GROUP: StringName = &"escape_system"
const HIDDEN: StringName = &"hidden"
const KNOWN: StringName = &"known"
const CHOSEN: StringName = &"chosen"
const READY: StringName = &"ready"
const UNDERWAY: StringName = &"underway"
const DONE: StringName = &"done"
const CLOSED: StringName = &"closed"
const ASH: StringName = &"ash"

var clock: CauterizeClock = CauterizeClock.new()
## The route the player plans to take, or empty.
var chosen: StringName = &""

var _known: Dictionary[StringName, bool] = {}
## The route whose last step runs, and the one that led out.
var _underway: StringName = &""
var _done: StringName = &""
## Items in the bags of the routes: route, then requirement, then how many.
var _packed: Dictionary[StringName, Dictionary] = {}
var _survivors: Array[StringName] = []
var _announced: Dictionary[StringName, StringName] = {}
var _has_ended: bool = false
var _until_refresh: float = 0.0
var _glow: CauterizeGlow = CauterizeGlow.new()
var _tuning: TuningTable = Content.tuning(&"escape")


static func current(tree: SceneTree) -> EscapeSystem:
	return tree.get_first_node_in_group(GROUP) as EscapeSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_child(_glow)
	Services.save.register_section(&"escape", save_state, load_state)
	Events.world.day_started.connect(_on_day_started)
	Events.world.hour_passed.connect(_on_hour_passed)
	Events.progress.quest_changed.connect(_on_quest_changed)
	Events.progress.ending_reached.connect(_on_ending_reached)


func _process(delta: float) -> void:
	_check_deadline()
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		refresh()


## Looks at the world now. Happens by itself several times a second.
func refresh() -> void:
	_until_refresh = _tuning.number("refresh_seconds")
	for def: RouteDef in RouteDef.all():
		if not _known.has(def.id) and StoryRules.all_met(def.known_when):
			_known[def.id] = true
		_announce(def)


# --- Routes


func state_of(id: StringName) -> StringName:
	if id == _done:
		return DONE
	if id == _underway:
		return UNDERWAY
	if not _known.has(id):
		return HIDDEN
	var def: RouteDef = RouteDef.find(id)
	if not def.closed_when.is_empty() and StoryRules.all_met(def.closed_when):
		return CLOSED
	if id != chosen:
		return KNOWN
	var is_ready: bool = def.needs.all(
		func(need: RouteRequirement) -> bool: return is_met(id, need)
	)
	return READY if is_ready else CHOSEN


## In-game hours that the open requirements of a route take, as a rough guess. What the player
## already carries counts as done.
func hours_needed(id: StringName) -> float:
	var inventory: InventoryComponent = StoryRule.inventory()
	var hours: float = 0.0
	for need: RouteRequirement in RouteDef.find(id).needs:
		var is_carried: bool = (
			need.item != &""
			and inventory != null
			and inventory.count_of(need.item) >= need.count - packed(id, need)
		)
		if not is_met(id, need) and not is_carried:
			hours += need.hours if need.hours > 0.0 else _tuning.number("board.hours_per_need")
	return hours


## Whether the state will probably burn before the route can be begun. Only once the player
## knows the date.
func is_too_late(id: StringName) -> bool:
	if not clock.is_known or not clock.is_running() or state_of(id) in [UNDERWAY, DONE, CLOSED]:
		return false
	return hours_needed(id) > clock.hours_left()


## Every route on the board, in its order.
func on_board() -> Array[RouteDef]:
	return RouteDef.all().filter(func(def: RouteDef) -> bool: return state_of(def.id) != HIDDEN)


func is_met(id: StringName, need: RouteRequirement) -> bool:
	if need.item != &"":
		return packed(id, need) >= need.count
	return StoryRules.all_met(need.when)


func packed(id: StringName, need: RouteRequirement) -> int:
	return _packed.get(id, {}).get(need.id, 0) as int


## Pins a route to the board whatever its conditions say.
func reveal(id: StringName) -> void:
	_known[id] = true
	refresh()


## Makes a route the plan. Not while the last step of one runs.
func choose(id: StringName) -> bool:
	if _underway != &"" or state_of(id) != KNOWN:
		return false
	chosen = id
	refresh()
	return true


## How many items that the route still needs are in the player's backpack.
func packable(id: StringName) -> int:
	var inventory: InventoryComponent = StoryRule.inventory()
	if inventory == null or state_of(id) != CHOSEN:
		return 0
	var total: int = 0
	var spoken_for: Dictionary[StringName, int] = {}
	for need: RouteRequirement in RouteDef.find(id).needs:
		if need.item != &"":
			var taken: int = spoken_for.get(need.item, 0)
			var free: int = inventory.count_of(need.item) - taken
			var moved: int = clampi(need.count - packed(id, need), 0, maxi(free, 0))
			spoken_for[need.item] = taken + moved
			total += moved
	return total


## Moves what the player carries into the bag of the route, and returns how many items.
func pack(id: StringName) -> int:
	if packable(id) == 0:
		return 0
	var inventory: InventoryComponent = StoryRule.inventory()
	var total: int = 0
	for need: RouteRequirement in RouteDef.find(id).needs:
		if need.item == &"":
			continue
		var missing: int = need.count - packed(id, need)
		var moved: int = clampi(inventory.count_of(need.item), 0, missing)
		if moved > 0 and inventory.spend(need.item, moved):
			_set_packed(id, need.id, packed(id, need) + moved)
			total += moved
	refresh()
	return total


## Packs everything for free. For debugging and tests.
func fill_bag(id: StringName) -> void:
	for need: RouteRequirement in RouteDef.find(id).needs:
		if need.item != &"":
			_set_packed(id, need.id, need.count)
	refresh()


## Takes this many of one requirement out of the bag for good, such as what sank with a boat.
func lose(id: StringName, need: StringName, count: int) -> void:
	_set_packed(id, need, maxi((_packed.get(id, {}).get(need, 0) as int) - count, 0))
	refresh()


func has_packed(id: StringName) -> bool:
	return not (_packed.get(id, {}) as Dictionary).is_empty()


## Gives everything in the bag back. What does not fit falls at the player's feet.
func unpack(id: StringName) -> void:
	if id == _underway or id == _done:
		return
	for need: RouteRequirement in RouteDef.find(id).needs:
		var count: int = packed(id, need)
		if count > 0:
			_set_packed(id, need.id, 0)
			StoryRules.apply_all([{"do": "give_item", "item": String(need.item), "count": count}])
	refresh()


## Starts the last step. Its quest starts by itself, because it waits for this state.
func begin(id: StringName) -> bool:
	if state_of(id) != READY:
		return false
	_underway = id
	refresh()
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests != null:
		quests.refresh()
	return true


# --- The deadline


## The player finds out when it falls.
func learn_cauterize() -> void:
	if clock.is_known:
		return
	clock.is_known = true
	EscapeEvents.bus().cauterize_changed.emit()
	if clock.is_running():
		_toast(&"escape.toast.learned", {"day": clock.day()})


## Pushes it back. Each `action` counts once.
func delay_cauterize(action: StringName, days: int) -> void:
	var won: int = clock.delay(action, days)
	if won > 0:
		EscapeEvents.bus().cauterize_changed.emit()
		_toast(&"escape.toast.delayed", {"days": won})


func stop_cauterize() -> void:
	if clock.is_stopped:
		return
	clock.is_stopped = true
	EscapeEvents.bus().cauterize_changed.emit()
	_toast(&"escape.toast.stopped", {})


# --- People


## Counts someone as saved, or no longer, for the epilogue.
func set_survivor(npc_id: StringName, saved: bool = true) -> void:
	if saved == (npc_id in _survivors):
		return
	if saved:
		_survivors.append(npc_id)
	else:
		_survivors.erase(npc_id)
	EscapeEvents.bus().survivor_changed.emit(npc_id, saved)


## Everyone who was saved and still lives.
func survivors() -> Array[StringName]:
	var people: NpcSystem = NpcSystem.current(get_tree())
	return _survivors.filter(
		func(id: StringName) -> bool: return people == null or people.is_alive(id)
	)


# --- Saving


func save_state() -> Dictionary:
	var bags: Dictionary = {}
	for id: StringName in _packed:
		bags[String(id)] = {}
		for need: StringName in _packed[id]:
			bags[String(id)][String(need)] = _packed[id][need]
	return {
		"known": _known.keys().map(func(id: StringName) -> String: return String(id)),
		"chosen": String(chosen),
		"underway": String(_underway),
		"packed": bags,
		"survivors": _survivors.map(func(id: StringName) -> String: return String(id)),
		"cauterize": clock.save_state(),
	}


func load_state(state: Dictionary) -> void:
	_known.clear()
	_packed.clear()
	_survivors.clear()
	_announced.clear()
	_done = &""
	_has_ended = false
	# A route that was cut from the game is forgotten.
	for id: String in state["known"]:
		if _exists(id):
			_known[StringName(id)] = true
	chosen = StringName(state["chosen"] as String) if _exists(state["chosen"]) else &""
	_underway = StringName(state["underway"] as String) if _exists(state["underway"]) else &""
	var bags: Dictionary = state["packed"]
	for id: String in bags:
		if _exists(id):
			for need: String in bags[id]:
				_store(StringName(id), StringName(need), int(bags[id][need] as float))
	for id: String in state["survivors"]:
		_survivors.append(StringName(id))
	clock.load_state(state["cauterize"] as Dictionary)
	# What the save already knew is no news.
	for def: RouteDef in RouteDef.all():
		_announced[def.id] = state_of(def.id)


# --- Inside


func _exists(id: String) -> bool:
	return Content.registry(RouteDef.KIND).has(StringName(id))


func _store(id: StringName, need: StringName, count: int) -> void:
	var bag: Dictionary = _packed.get_or_add(id, {})
	if count > 0:
		bag[need] = count
	else:
		bag.erase(need)


func _set_packed(id: StringName, need: StringName, count: int) -> void:
	_store(id, need, count)
	EscapeEvents.bus().gear_changed.emit(id, need)


func _announce(def: RouteDef) -> void:
	var state: StringName = state_of(def.id)
	var before: StringName = _announced.get(def.id, HIDDEN)
	if state == before:
		return
	_announced[def.id] = state
	Events.progress.route_changed.emit(def.id, state)
	var route: Dictionary = {"route": Localization.text(def.name_key)}
	if before == HIDDEN:
		_toast(&"escape.toast.known", route)
	elif state == READY:
		_toast(&"escape.toast.ready", route)
	elif state == CLOSED:
		_toast(&"escape.toast.closed", route)


func _on_quest_changed(quest_id: StringName, state: StringName) -> void:
	if _underway == &"" or RouteDef.find(_underway).finale != quest_id:
		return
	if state == QuestLog.COMPLETED:
		_done = _underway
		_underway = &""
		# The quest still has to apply its effects, which may change the ending.
		_leave.call_deferred()
	elif state == QuestLog.FAILED:
		var route: Dictionary = {"route": Localization.text(RouteDef.find(_underway).name_key)}
		_underway = &""
		_toast(&"escape.toast.failed", route)


func _leave() -> void:
	# Something else may have ended the run in the same moment.
	if _done != &"" and not _has_ended:
		refresh()
		Events.progress.ending_reached.emit(EndingDef.short(RouteDef.find(_done).ending))


## The world still stands until the end of this frame. Keeps what the ending needs.
func _on_ending_reached(ending_id: StringName) -> void:
	if not _has_ended:
		_has_ended = true
		EscapeOutcome.last = EscapeOutcome.capture(ending_id, self)
		_spend_one_life(EndingDef.find(ending_id))


## An ending that the player does not survive counts as death, so nothing brings the run back.
func _spend_one_life(ending: EndingDef) -> void:
	var slot: StringName = (Services.other(&"flow") as FlowService).current_slot
	if ending != null and ending.resume and slot != &"" and RunMode.current().is_one_life():
		(Services.save as SaveFiles).delete_run(slot)


func _check_deadline() -> void:
	var is_due: bool = not _has_ended and _done == &"" and clock.is_due()
	var is_held: bool = is_due and is_strike_held()
	if is_held and not _glow.is_running:
		var seconds: float = _tuning.number("cauterize.broadcast_seconds")
		Events.ui.subtitle_requested.emit(
			&"escape.cauterize.speaker", &"escape.cauterize.broadcast.held", seconds
		)
	_glow.is_running = is_held
	if is_due and not is_held:
		Events.progress.ending_reached.emit(ASH)


## Whoever is on the last step of a route gets to finish it. The bombs fall elsewhere first, but
## not for ever, or setting out would be a way to stop the clock.
func is_strike_held() -> bool:
	return _underway != &"" and clock.hours_left() > -_tuning.number("cauterize.hold_hours")


func _on_day_started(_day: int) -> void:
	if not clock.is_running():
		return
	var days: int = clock.days_left()
	# In the last days nobody can miss what is coming.
	if days <= _tuning.integer("cauterize.reveal_days_left"):
		learn_cauterize()
	if clock.is_known and float(days) in _tuning.numbers("cauterize.warn_days_left"):
		if days == 0:
			_toast(&"escape.cauterize.today", {})
		else:
			_toast(&"escape.cauterize.warning", {"days": days})


func _on_hour_passed(_day: int, _hour: int) -> void:
	# Here and not only once a frame, because sleep passes many hours in one.
	_check_deadline()
	var hours: int = roundi(clock.hours_left())
	if not clock.is_running() or _has_ended:
		return
	if float(hours) in _tuning.numbers("cauterize.broadcast_hours_left"):
		var text: StringName = StringName("escape.cauterize.broadcast.%d" % hours)
		var seconds: float = _tuning.number("cauterize.broadcast_seconds")
		Events.ui.subtitle_requested.emit(&"escape.cauterize.speaker", text, seconds)


func _toast(text_key: StringName, params: Dictionary) -> void:
	Events.ui.toast_requested.emit(text_key, params)
