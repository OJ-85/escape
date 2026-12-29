class_name NightContentDef
extends ContentDef
## What night spawns and night events have in common: a price, and when and where they appear.

var cost: float = 1.0
var weight: float = 1.0
var min_day: int = 1
var regions: Array[StringName] = []
var elsewhere_from_day: int = 0


func is_open(day: int, region: StringName) -> bool:
	if day < min_day:
		return false
	if regions.is_empty() or region in regions:
		return true
	return elsewhere_from_day > 0 and day >= elsewhere_from_day


## Draws one of them by weight, or null when there are none.
static func pick(from: Array[NightContentDef], random: RandomNumberGenerator) -> NightContentDef:
	var total: float = 0.0
	for def: NightContentDef in from:
		total += def.weight
	var left: float = random.randf() * total
	for def: NightContentDef in from:
		left -= def.weight
		if left < 0.0:
			return def
	return null if from.is_empty() else from[-1]
