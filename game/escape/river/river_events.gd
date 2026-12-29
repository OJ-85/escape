class_name RiverEvents
extends RefCounted
## What happens on the river. `RiverEvents.bus()`.

@warning_ignore_start("unused_signal")
signal run_started(course: StringName)
## `result` is one of the constants below.
signal run_ended(course: StringName, result: StringName)
@warning_ignore_restore("unused_signal")

const FINISHED: StringName = &"finished"
const WRECKED: StringName = &"wrecked"
## The player died, or was taken away by something else.
const LEFT: StringName = &"left"


static func bus() -> RiverEvents:
	return Events.domain(&"river") as RiverEvents
