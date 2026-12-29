class_name AppEvents
extends RefCounted
## Application state. Emitted by GameFlow and Settings.

@warning_ignore_start("unused_signal")
## The game state machine moved. Names are in GameFlow.STATE_NAMES.
signal flow_changed(from: StringName, to: StringName)
## A player setting has a new value.
signal setting_changed(id: StringName, value: Variant)
signal new_game_started(run_seed: int)
