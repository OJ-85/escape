class_name WorldEvents
extends RefCounted
## Time of day and the playable world.

@warning_ignore_start("unused_signal")
## Phases are &"dawn", &"day", &"dusk" and &"night".
signal phase_changed(from: StringName, to: StringName)
signal hour_passed(day: int, hour: int)
## A new day begins at dawn, so a night belongs to the day before it.
signal day_started(day: int)
signal world_ready(world: WorldRoot)
signal entity_level_changed(entity: Node, from: Layers.Level, to: Layers.Level)
signal location_entered(location_id: StringName)
signal door_changed(door: Node, is_open: bool)
