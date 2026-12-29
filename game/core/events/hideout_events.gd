class_name HideoutEvents
extends RefCounted
## The player's hideouts and the night siege.

@warning_ignore_start("unused_signal")
signal claimed(hideout_id: StringName)
## 0 to 100.
signal heat_changed(hideout_id: StringName, heat: float)
signal power_changed(hideout_id: StringName, powered: bool)
signal slept(hideout_id: StringName, hours: float)
signal siege_started(hideout_id: StringName)
signal siege_ended(hideout_id: StringName)
