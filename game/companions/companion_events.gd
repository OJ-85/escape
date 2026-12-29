class_name CompanionEvents
extends RefCounted
## What happens to companions: `Events.domain(&"companions") as CompanionEvents`.
## Everybody is named by their `npc` ID.

@warning_ignore_start("unused_signal")
signal joined(npc_id: StringName)
signal order_changed(npc_id: StringName, order: StringName)
## The first time that they are safe in a hideout.
signal reached_home(npc_id: StringName)
signal went_down(npc_id: StringName)
signal got_up(npc_id: StringName)
signal died(npc_id: StringName)


static func bus() -> CompanionEvents:
	return Events.domain(&"companions") as CompanionEvents
