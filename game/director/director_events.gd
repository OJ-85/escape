class_name DirectorEvents
extends RefCounted
## Events of the night: `Events.domain(&"director") as DirectorEvents`.

@warning_ignore_start("unused_signal")
signal night_planned(plan: NightPlan)
## `units` is how many infected are on their way.
signal wave_released(index: int, units: int)
signal infected_sent(infected: Infected)
signal event_started(event_id: StringName)
signal event_ended(event_id: StringName)
## Everything electric within the radius should stop for this long.
signal power_cut(at: Vector2, radius_m: float, seconds: float)
