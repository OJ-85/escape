class_name AmbientLight
extends RefCounted
## The colour of the sky's light over the day, from the `ambient` table in the tuning file.
## Each phase has its own keys from 0 to 1, so moving a phase moves its light with it.
##
## A key may state its `exposure`. Eyes get used to the dark and screens do not, so the night is
## drawn lighter than it counts for hiding.


static func sky(phase: StringName, progress: float) -> Color:
	var keys: Array[Dictionary] = _around(phase, progress)
	return _colour(keys[0]).lerp(_colour(keys[1]), _share(keys, progress))


## Exposure under the open sky, from 0 to 1.
static func sky_exposure(phase: StringName, progress: float) -> float:
	var keys: Array[Dictionary] = _around(phase, progress)
	return lerpf(_exposure(keys[0]), _exposure(keys[1]), _share(keys, progress))


## Below ground there is no sky, so the hour does not matter.
static func below() -> Color:
	return Color.html(Content.tuning(&"senses").table("ambient")["below"] as String)


## Exposure that a light of this colour gives.
static func exposure(colour: Color) -> float:
	return clampf(colour.get_luminance(), 0.0, 1.0)


## The keys before and after a moment.
static func _around(phase: StringName, progress: float) -> Array[Dictionary]:
	var keys: Array = Content.tuning(&"senses").table("ambient")[String(phase)]
	var before: Dictionary = keys[0]
	for key: Dictionary in keys:
		if key["at"] as float >= progress:
			return [before, key]
		before = key
	return [before, before]


static func _share(keys: Array[Dictionary], progress: float) -> float:
	var start: float = keys[0]["at"]
	var end: float = keys[1]["at"]
	return inverse_lerp(start, end, progress) if end > start else 0.0


static func _exposure(key: Dictionary) -> float:
	return key.get("exposure", exposure(_colour(key))) as float


static func _colour(key: Dictionary) -> Color:
	return Color.html(key["colour"] as String)
