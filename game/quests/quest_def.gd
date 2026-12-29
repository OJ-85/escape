class_name QuestDef
extends ContentDef
## A quest from content/quests: stages in order, each with objectives.
## See docs/features/quests.md.

var title_key: StringName = &""
var summary_key: StringName = &""
var faction: StringName = &""
var hidden: bool = false
var auto_start: bool = false
var requires: Array[Dictionary] = []
var fail_when: Array[Dictionary] = []
var on_start: Array[Dictionary] = []
var on_complete: Array[Dictionary] = []
var on_fail: Array[Dictionary] = []
## Zero means no limit.
var limit_hours: float = 0.0
## Below zero means that it can be done only once.
var repeat_after_hours: float = -1.0
var stages: Array[Dictionary] = []


func has_stage(stage_id: StringName) -> bool:
	return _index_of(stage_id) >= 0


func stage(stage_id: StringName) -> Dictionary:
	var index: int = _index_of(stage_id)
	return stages[index] if index >= 0 else {}


func objectives(stage_id: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(stage(stage_id).get("objectives", []) as Array)
	return result


func objective(stage_id: StringName, objective_id: StringName) -> Dictionary:
	for data: Dictionary in objectives(stage_id):
		if data["id"] == String(objective_id):
			return data
	return {}


static func needed(objective_data: Dictionary) -> int:
	return int(objective_data.get("count", 1.0) as float)


## Where the quest goes once a stage is finished. Empty at the end.
func stage_after(stage_id: StringName) -> StringName:
	var ways: Array = stage(stage_id).get("next", [])
	for way: Dictionary in ways:
		if StoryRules.all_met(way.get("when", []) as Array):
			return &"" if way["to"] == "end" else StringName(way["to"] as String)
	var index: int = _index_of(stage_id) + 1
	return StringName(stages[index]["id"] as String) if index < stages.size() else &""


func _index_of(stage_id: StringName) -> int:
	for index: int in stages.size():
		if stages[index]["id"] == String(stage_id):
			return index
	return -1
