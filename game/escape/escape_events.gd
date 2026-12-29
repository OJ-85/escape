class_name EscapeEvents
extends RefCounted
## The escape board and the Cauterize clock: `Events.domain(&"escape") as EscapeEvents`.
## The state of a route and the end of a run are announced on Events.progress.

@warning_ignore_start("unused_signal")
signal board_opened
## Gear went into the bag of a route, or came out of it.
signal gear_changed(route_id: StringName, requirement_id: StringName)
## The date became known, moved, or no longer matters.
signal cauterize_changed
signal survivor_changed(npc_id: StringName, saved: bool)


static func bus() -> EscapeEvents:
	return Events.domain(&"escape") as EscapeEvents
