class_name MilitaryMineRules
extends RefCounted
## When a mine shows itself and what it takes to outrun one. A mine is fair because its mark
## depends on nothing but the distance: not on light, weather, or where the player looks.


## How clearly a mine is marked, from 0 to 1. It is 1 from `mark.clear_m` on.
static func mark_strength(distance_m: float) -> float:
	var tuning: TuningTable = Content.tuning(&"military")
	return clampf(
		inverse_lerp(tuning.number("mark.show_m"), tuning.number("mark.clear_m"), distance_m),
		0.0,
		1.0
	)


## Time from a clear mark to the first step on the mine, for somebody who runs straight at it.
static func warning_seconds(speed_mps: float) -> float:
	var tuning: TuningTable = Content.tuning(&"military")
	var gap_m: float = tuning.number("mark.clear_m") - tuning.number("mine.trigger_m")
	return gap_m / speed_mps


## Seconds between two ticks. They come faster the nearer the player is.
static func tick_seconds(distance_m: float) -> float:
	var tuning: TuningTable = Content.tuning(&"military")
	var share: float = clampf(distance_m / tuning.number("mark.show_m"), 0.0, 1.0)
	return lerpf(tuning.number("mark.tick_near_s"), tuning.number("mark.tick_far_s"), share)
