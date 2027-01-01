class_name NpcDef
extends ContentDef
## Someone who can be spoken with, from content/npcs. See docs/features/npc.md.

var name_key: StringName = &""
var portrait: StringName = &""
var faction: StringName = &""
var rig: StringName = &"rig.player"
## The clothes, see ArtRig.wear. `colour` tints them.
var look: StringName = &"survivor"
var colour: Color = Color.WHITE
var health: float = 100.0
var essential: bool = false
var walk_speed_mps: float = 1.6
var barks: Array[StringName] = []
var occupation: StringName = &"lean"
var station: StringName = &""
var schedule: Array[Dictionary] = []


func _loaded() -> void:
	schedule.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return (a["from"] as float) < (b["from"] as float)
	)


## What the schedule says for an hour: the latest entry that has begun and whose conditions
## are met. Past midnight that is the last entry of the day before. Empty without a schedule.
func entry_at(hour: float) -> Dictionary:
	var fallback: Dictionary = {}
	var result: Dictionary = {}
	for entry: Dictionary in schedule:
		if not StoryRules.all_met(entry.get("when", []) as Array):
			continue
		fallback = entry
		if hour >= (entry["from"] as float):
			result = entry
	return result if not result.is_empty() else fallback
