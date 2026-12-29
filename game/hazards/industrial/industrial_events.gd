class_name IndustrialEvents
extends RefCounted
## What happens to machines and pipes. `IndustrialEvents.bus()`.

@warning_ignore_start("unused_signal")
signal valve_turned(location_id: StringName, line: StringName, is_open: bool)
signal circuit_changed(location_id: StringName, circuit: StringName, is_live: bool)
## One circuit too many was switched on, and all of them are off.
signal grid_tripped(location_id: StringName)
signal gas_burned(at: Vector2, level: Layers.Level, strength: float)
signal load_landed(at: Vector2, level: Layers.Level)
@warning_ignore_restore("unused_signal")


static func bus() -> IndustrialEvents:
	return Events.domain(&"industrial") as IndustrialEvents
