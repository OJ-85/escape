class_name QuestLog
extends Node
## Every quest of the run: which can start, which are running and how they end. Also keeps the
## story flags. A world system. See docs/features/quests.md.
##
## Effects can finish other objectives or start other quests, so nothing moves on inside a
## signal. Changes mark a quest, and `_settle` takes the marked ones forward one at a time.

const GROUP: StringName = &"quest_log"
const LOCKED: StringName = &"locked"
const AVAILABLE: StringName = &"available"
const ACTIVE: StringName = &"active"
const COMPLETED: StringName = &"completed"
const FAILED: StringName = &"failed"

## The quest that the display follows, or empty.
var tracked: StringName = &"":
	set = _set_tracked

var _progress: Dictionary[StringName, QuestProgress] = {}
var _flags: Dictionary[StringName, bool] = {}
var _marked: Array[StringName] = []
var _is_settling: bool = false
var _until_refresh: float = 0.0
var _tuning: TuningTable = Content.tuning(&"quests")


static func current(tree: SceneTree) -> QuestLog:
	return tree.get_first_node_in_group(GROUP) as QuestLog


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(&"quests", save_state, load_state)


func _exit_tree() -> void:
	_stop_all()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		refresh()


## Looks at the world now. Happens by itself several times a second.
func refresh() -> void:
	_until_refresh = _tuning.number("refresh_seconds")
	for id: StringName in active():
		var progress: QuestProgress = _progress[id]
		# An effect of the quest before it may have ended this one.
		if progress.state != ACTIVE:
			continue
		for objective: QuestObjective in progress.live.duplicate():
			objective.refresh()
		if progress.state == ACTIVE and _has_run_out(progress):
			fail(id)
	for def: ContentDef in Content.quests.all():
		if (def as QuestDef).auto_start and state_of(def.id) == AVAILABLE:
			start(def.id)


# --- Asking


func state_of(id: StringName) -> StringName:
	var progress: QuestProgress = _progress.get(id)
	var def: QuestDef = Content.quests.get_def(id) as QuestDef
	if def == null:
		return LOCKED
	if progress != null and not _can_repeat(progress):
		return progress.state
	return AVAILABLE if StoryRules.all_met(def.requires) else _state_when_locked(progress)


## The current stage, or empty when the quest is not running.
func stage_of(id: StringName) -> StringName:
	var progress: QuestProgress = _progress.get(id)
	return progress.stage if progress != null and progress.state == ACTIVE else &""


func is_objective_done(id: StringName, objective_id: StringName) -> bool:
	var progress: QuestProgress = _progress.get(id)
	return progress != null and progress.is_objective_done(objective_id)


## For the journal. Null when the quest never started.
func progress_of(id: StringName) -> QuestProgress:
	return _progress.get(id)


## Running quests, oldest first.
func active() -> Array[StringName]:
	return _with_state([ACTIVE])


## Quests that are over, in the order they started.
func ended() -> Array[StringName]:
	return _with_state([COMPLETED, FAILED])


func wants_place(place_id: StringName) -> bool:
	for id: StringName in active():
		for objective: QuestObjective in _progress[id].live:
			if objective.wants_place(place_id):
				return true
	return false


func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


# --- Changing


func set_flag(flag: StringName, value: bool = true) -> void:
	if value == has_flag(flag):
		return
	if value:
		_flags[flag] = true
	else:
		_flags.erase(flag)
	StoryEvents.bus().flag_changed.emit(flag, value)


## Starts a quest that is available. With `force` also one whose conditions are not met.
func start(id: StringName, force: bool = false) -> bool:
	var state: StringName = state_of(id)
	var def: QuestDef = Content.quests.get_def(id) as QuestDef
	if def == null or state == ACTIVE or (state != AVAILABLE and not force):
		return false
	var progress: QuestProgress = QuestProgress.new()
	progress.def = def
	progress.started_at = GameClock.total_minutes()
	progress.stage = StringName(def.stages[0]["id"] as String)
	# Erased first, so that a repeated quest counts as the newest.
	_progress.erase(id)
	_progress[id] = progress
	_announce(progress, &"quests.toast.started")
	if not def.hidden and tracked == &"":
		tracked = id
	StoryRules.apply_all(def.on_start)
	if progress.state == ACTIVE:
		_open_stage(progress)
	_settle()
	return true


func fail(id: StringName) -> void:
	var progress: QuestProgress = _progress.get(id)
	if progress != null and progress.state == ACTIVE:
		_end(progress, FAILED)


## Counts an objective of the current stage as done, whatever its type.
func finish_objective(id: StringName, objective_id: StringName) -> void:
	var progress: QuestProgress = _progress.get(id)
	if progress == null or progress.state != ACTIVE:
		return
	if progress.is_objective_done(objective_id):
		return
	if progress.def.objective(progress.stage, objective_id).is_empty():
		return
	progress.forced[objective_id] = true
	Events.progress.objective_changed.emit(id, objective_id)
	_mark(id)


# --- Saving


func save_state() -> Dictionary:
	var quests: Array[Dictionary] = []
	for id: StringName in _progress:
		var entry: Dictionary = _progress[id].to_dict()
		entry["id"] = String(id)
		quests.append(entry)
	return {
		"quests": quests,
		"flags": _flags.keys().map(func(flag: StringName) -> String: return String(flag)),
		"tracked": String(tracked),
	}


func load_state(state: Dictionary) -> void:
	_stop_all()
	_progress.clear()
	_flags.clear()
	_marked.clear()
	for flag: String in state["flags"]:
		_flags[StringName(flag)] = true
	for entry: Dictionary in state["quests"]:
		var id: StringName = StringName(entry["id"] as String)
		# A quest that was cut from the game is forgotten.
		if not Content.quests.has(id):
			continue
		var def: QuestDef = Content.quests.get_def(id) as QuestDef
		var progress: QuestProgress = QuestProgress.from_dict(def, entry)
		if progress.state == ACTIVE and _has_lost_its_place(progress):
			continue
		_progress[id] = progress
		if progress.state == ACTIVE:
			_start_objectives(progress)
	tracked = StringName(state["tracked"] as String)


# --- Inside


## After an update a run can have a new layout, without a place that a quest still leads to. Such
## a quest is forgotten, so that it can be taken again if it is offered.
func _has_lost_its_place(progress: QuestProgress) -> bool:
	for data: Dictionary in progress.def.objectives(progress.stage):
		var place: String = data.get("location", data.get("at", "")) as String
		if (
			place.begins_with("location.")
			and not progress.is_objective_done(StringName(data["id"] as String))
			and not StoryRules.is_met({"if": "place_stands", "location": place})
		):
			return true
	return false


func _with_state(states: Array[StringName]) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in _progress:
		if _progress[id].state in states:
			result.append(id)
	return result


func _can_repeat(progress: QuestProgress) -> bool:
	if progress.state == ACTIVE or progress.def.repeat_after_hours < 0.0:
		return false
	var rested: float = GameClock.total_minutes() - progress.ended_at
	return rested >= progress.def.repeat_after_hours * 60.0


func _state_when_locked(progress: QuestProgress) -> StringName:
	return LOCKED if progress == null else progress.state


func _has_run_out(progress: QuestProgress) -> bool:
	if progress.hours_left() <= 0.0:
		return true
	var reasons: Array[Dictionary] = progress.def.fail_when
	return not reasons.is_empty() and StoryRules.all_met(reasons)


func _mark(id: StringName) -> void:
	if id not in _marked:
		_marked.append(id)
	_settle()


func _settle() -> void:
	if _is_settling:
		return
	_is_settling = true
	while not _marked.is_empty():
		var progress: QuestProgress = _progress.get(_marked.pop_front())
		if progress != null and progress.state == ACTIVE:
			_advance(progress)
	_is_settling = false


func _advance(progress: QuestProgress) -> void:
	for data: Dictionary in progress.def.objectives(progress.stage):
		var id: StringName = StringName(data["id"] as String)
		if progress.is_objective_done(id) and not progress.finished.has(id):
			progress.finished[id] = true
			StoryRules.apply_all(data.get("on_done", []) as Array)
	if progress.state != ACTIVE or not progress.is_stage_done():
		return
	progress.stop_objectives()
	StoryRules.apply_all(progress.def.stage(progress.stage).get("on_done", []) as Array)
	if progress.state != ACTIVE:
		return
	var next: StringName = progress.def.stage_after(progress.stage)
	if next == &"":
		_end(progress, COMPLETED)
		return
	progress.stage = next
	_open_stage(progress)


func _open_stage(progress: QuestProgress) -> void:
	progress.counts.clear()
	progress.forced.clear()
	# A quest may come back to a stage, which then has to be done again.
	for data: Dictionary in progress.def.objectives(progress.stage):
		progress.finished.erase(StringName(data["id"] as String))
	StoryEvents.bus().stage_changed.emit(progress.def.id, progress.stage)
	_start_objectives(progress)
	for objective: QuestObjective in progress.live.duplicate():
		objective.refresh()


func _start_objectives(progress: QuestProgress) -> void:
	for data: Dictionary in progress.def.objectives(progress.stage):
		var type: StringName = StringName(data["type"] as String)
		var entry: ExtensionEntry = Extensions.pick(&"quest_objectives", type)
		if entry == null:
			push_error("%s: unknown objective type %s" % [progress.def.id, type])
			continue
		var objective: QuestObjective = entry.create() as QuestObjective
		objective.quest_id = progress.def.id
		objective.id = StringName(data["id"] as String)
		objective.data = data
		objective.needed = QuestDef.needed(data)
		objective.count = progress.counts.get(objective.id, 0)
		objective.progressed.connect(_on_progressed)
		progress.live.append(objective)
		objective.begin()


func _on_progressed(objective: QuestObjective) -> void:
	var progress: QuestProgress = _progress.get(objective.quest_id)
	if progress == null or objective not in progress.live or progress.forced.has(objective.id):
		return
	progress.counts[objective.id] = objective.count
	Events.progress.objective_changed.emit(objective.quest_id, objective.id)
	_mark(objective.quest_id)


func _end(progress: QuestProgress, state: StringName) -> void:
	progress.stop_objectives()
	progress.state = state
	progress.ended_at = GameClock.total_minutes()
	var is_completed: bool = state == COMPLETED
	if tracked == progress.def.id:
		tracked = _next_to_track()
	_announce(progress, &"quests.toast.completed" if is_completed else &"quests.toast.failed")
	StoryRules.apply_all(progress.def.on_complete if is_completed else progress.def.on_fail)


func _announce(progress: QuestProgress, toast: StringName) -> void:
	Events.progress.quest_changed.emit(progress.def.id, progress.state)
	if not progress.def.hidden:
		var title: String = Localization.text(progress.def.title_key)
		Events.ui.toast_requested.emit(toast, {"quest": title})


## The newest running quest that the player knows of.
func _next_to_track() -> StringName:
	var result: StringName = &""
	for id: StringName in active():
		if not _progress[id].def.hidden:
			result = id
	return result


func _set_tracked(id: StringName) -> void:
	if tracked == id:
		return
	tracked = id
	StoryEvents.bus().tracked_changed.emit(id)


func _stop_all() -> void:
	for id: StringName in _progress:
		_progress[id].stop_objectives()
