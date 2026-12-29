class_name FxEvents
extends RefCounted
## Requests for visual effects. Anyone may emit them.

@warning_ignore_start("unused_signal")
signal effect_requested(id: StringName, at: Vector2, level: Layers.Level, params: Dictionary)
## Strength from 0 to 1.
signal shake_requested(strength: float, seconds: float)
signal hit_stop_requested(seconds: float)
## Pushes the view once in a direction. Strength from 0 to 1.
signal kick_requested(direction: Vector2, strength: float)
