class_name PaperConduct
extends RefCounted
## What somebody in uniform is doing that a real contractor would not, and how fast it makes
## the people who see it wonder. Knows nothing of the world, so the rules can be tested alone.

const WEAPON: StringName = &"weapon"
const SPRINT: StringName = &"sprint"
const SNEAK: StringName = &"sneak"
const FACE: StringName = &"face"
const LINE: StringName = &"line"
const TRESPASS: StringName = &"trespass"
const VEINS: StringName = &"veins"
const CLOSE: StringName = &"close"
const NOTHING: StringName = &""

var is_armed: bool = false
var is_sprinting: bool = false
var is_sneaking: bool = false
## Somebody who knew the man in the papers has a clear view of the player's face.
var shows_face: bool = false
## Has a place in a line and does not keep it.
var is_out_of_line: bool = false
var is_trespassing: bool = false
var viral_load: float = 0.0
## Distance to the nearest person who watches, in metres.
var nearest_m: float = INF
## How well it is seen, from 0 for not at all to 1.
var attention: float = 0.0


## Everything that is wrong, the worst first.
func faults() -> Array[StringName]:
	var tuning: TuningTable = Content.tuning(&"paper")
	var found: Dictionary[StringName, bool] = {
		WEAPON: is_armed,
		SPRINT: is_sprinting,
		SNEAK: is_sneaking,
		FACE: shows_face,
		LINE: is_out_of_line,
		TRESPASS: is_trespassing,
		VEINS:
		viral_load >= tuning.number("veins.load") and nearest_m <= tuning.number("veins.within_m"),
		CLOSE: nearest_m <= tuning.number("close_m"),
	}
	var result: Array[StringName] = found.keys().filter(
		func(fault: StringName) -> bool: return found[fault]
	)
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return rate_of(a) > rate_of(b))
	return result


## What to tell the player to stop doing.
func worst() -> StringName:
	var all: Array[StringName] = faults()
	return NOTHING if all.is_empty() else all[0]


## Suspicion gained in a second under full attention. Faults add up.
func rate() -> float:
	var total: float = 0.0
	for fault: StringName in faults():
		total += rate_of(fault)
	return total


static func rate_of(fault: StringName) -> float:
	return Content.tuning(&"paper").number("conduct.%s" % fault)
