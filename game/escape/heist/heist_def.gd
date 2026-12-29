class_name HeistDef
extends ContentDef
## A step of an escape route that answers back, from content/heists. The player takes something,
## and then has to get away with it. See docs/features/heists.md.

const KIND: StringName = &"heists"

var away_m: float = 40.0
var least_seconds: float = 0.0
var carry_speed: float = 1.0
var noise: StringName = &""
var speaker_key: StringName = &""
## In the order of `after_s`.
var waves: Array[Dictionary] = []


static func find(heist_id: StringName) -> HeistDef:
	return Content.registry(KIND).get_def(heist_id) as HeistDef


func _loaded() -> void:
	waves.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return (a["after_s"] as float) < (b["after_s"] as float)
	)
