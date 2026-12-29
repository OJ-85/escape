class_name FxEvents
extends RefCounted
## Requests for visual effects. Anyone may emit them.

@warning_ignore_start("unused_signal")
signal effect_requested(id: StringName, at: Vector2, level: Layers.Level, params: Dictionary)
## Strength from 0 to 1.
signal shake_requested(strength: float, seconds: float)
signal hit_stop_requested(seconds: float)
