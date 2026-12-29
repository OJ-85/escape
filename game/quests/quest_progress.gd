class_name QuestProgress
extends RefCounted
## How far the player is with one quest. Kept by QuestLog, which is the only one to change it.

var def: QuestDef = null
## active, completed or failed. A quest that never started has no progress at all.
var state: StringName = QuestLog.ACTIVE
var stage: StringName = &""
## Progress of the objectives of the current stage.
var counts: Dictionary[StringName, int] = {}
## Every objective finished so far, in any stage. Its `on_done` is applied when it gets here.
var finished: Dictionary[StringName, bool] = {}
## Objectives of the current stage that an effect finished, whatever their count.
var forced: Dictionary[StringName, bool] = {}
## Total in-game minutes.
var started_at: float = 0.0
var ended_at: float = 0.0
## The running objectives of the current stage.
var live: Array[QuestObjective] = []


func is_objective_done(id: StringName) -> bool:
	var data: Dictionary = def.objective(stage, id)
	if state != QuestLog.ACTIVE or data.is_empty():
		return finished.has(id)
	return forced.has(id) or counts.get(id, 0) >= QuestDef.needed(data)


func is_stage_done() -> bool:
	var any: bool = def.stage(stage).get("need", "all") == "any"
	for data: Dictionary in def.objectives(stage):
		if data.get("optional", false):
			continue
		if is_objective_done(StringName(data["id"] as String)) == any:
			return any
	return not any


## In-game hours until it fails, or INF.
func hours_left() -> float:
	if def.limit_hours <= 0.0:
		return INF
	return def.limit_hours - (GameClock.total_minutes() - started_at) / 60.0


func stop_objectives() -> void:
	for objective: QuestObjective in live:
		objective.end()
	live.clear()


func to_dict() -> Dictionary:
	return {
		"state": String(state),
		"stage": String(stage),
		"counts": _with_text_keys(counts),
		"finished": finished.keys().map(func(id: StringName) -> String: return String(id)),
		"forced": forced.keys().map(func(id: StringName) -> String: return String(id)),
		"started_at": started_at,
		"ended_at": ended_at,
	}


static func from_dict(quest: QuestDef, data: Dictionary) -> QuestProgress:
	var progress: QuestProgress = QuestProgress.new()
	progress.def = quest
	progress.state = StringName(data["state"] as String)
	progress.started_at = data["started_at"] as float
	progress.ended_at = data["ended_at"] as float
	progress.stage = StringName(data["stage"] as String)
	if not quest.has_stage(progress.stage):
		# The quest was rewritten after the save. Start it over instead of losing it.
		progress.stage = StringName(quest.stages[0]["id"] as String)
		return progress
	var saved_counts: Dictionary = data["counts"]
	for id: String in saved_counts:
		progress.counts[StringName(id)] = int(saved_counts[id] as float)
	for id: String in data["finished"]:
		progress.finished[StringName(id)] = true
	for id: String in data["forced"]:
		progress.forced[StringName(id)] = true
	return progress


static func _with_text_keys(source: Dictionary[StringName, int]) -> Dictionary:
	var result: Dictionary = {}
	for id: StringName in source:
		result[String(id)] = source[id]
	return result
