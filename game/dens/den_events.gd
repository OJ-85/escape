class_name DenEvents
extends RefCounted
## What happens in dens. `DenEvents.bus()`.

@warning_ignore_start("unused_signal")
signal den_entered(den_id: StringName)
signal den_left(den_id: StringName)
## The noise was too much, and the pack is up.
signal den_woke(den_id: StringName, at: Vector2)
## Announced once, when nothing of the pack is left.
signal den_cleared(den_id: StringName)
signal circuit_changed(circuit: StringName, live: bool)
@warning_ignore_restore("unused_signal")


static func bus() -> DenEvents:
	return Events.domain(&"dens") as DenEvents
