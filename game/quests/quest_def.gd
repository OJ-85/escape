class_name QuestDef
extends ContentDef
## A quest from content/quests: stages in order, each with objectives.
## See docs/features/quests.md.

## For tests and the console: the place that every objective with `places` takes. Below zero the
## run decides.
static var fixed_place: int = -1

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


## The objectives of a stage as this run has them, see `placed`.
func objectives(stage_id: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for data: Dictionary in stage(stage_id).get("objectives", []):
		result.append(placed(data))
	return result


func objective(stage_id: StringName, objective_id: StringName) -> Dictionary:
	for data: Dictionary in objectives(stage_id):
		if data["id"] == String(objective_id):
			return data
	return {}


static func needed(objective_data: Dictionary) -> int:
	return int(objective_data.get("count", 1.0) as float)


## An objective with `places` is at one of them, and at the same one for the whole run. It
## follows from the seed, so nothing has to be saved and people can know it beforehand.
func placed(data: Dictionary) -> Dictionary:
	if not data.has("places"):
		return data
	var places: Array = data["places"]
	var index: int = fixed_place
	if index < 0:
		var key: StringName = StringName("%s/%s" % [id, data["id"]])
		index = Rng.fixed(&"quest_places", key).randi_range(0, places.size() - 1)
	return data.merged(places[mini(index, places.size() - 1)] as Dictionary)


## Where an objective of any stage is in this run. Empty when it says nothing about it.
func place_of(objective_id: StringName) -> StringName:
	for each: Dictionary in stages:
		for data: Dictionary in each["objectives"]:
			if data["id"] == String(objective_id):
				return StringName(placed(data).get("at", "") as String)
	return &""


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
