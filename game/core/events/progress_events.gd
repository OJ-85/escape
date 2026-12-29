class_name ProgressEvents
extends RefCounted
## Quests, factions, experience, Viral Load and escape routes.

@warning_ignore_start("unused_signal")
signal quest_changed(quest_id: StringName, state: StringName)
signal objective_changed(quest_id: StringName, objective_id: StringName)
## -100 to 100.
signal reputation_changed(faction_id: StringName, value: int)
signal experience_gained(tree: StringName, amount: float)
signal skill_level_reached(tree: StringName, level: int)
## 0 to 100.
signal viral_load_changed(value: float)
signal viral_state_changed(from: StringName, to: StringName)
signal route_changed(route_id: StringName, state: StringName)
signal ending_reached(ending_id: StringName)
