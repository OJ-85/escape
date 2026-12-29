class_name AmbientLight
extends RefCounted
## The colour of the sky's light over the day, from the `ambient` table in the tuning file.
## Each phase has its own keys from 0 to 1, so moving a phase moves its light with it.


static func sky(phase: StringName, progress: float) -> Color:
	var keys: Array = Content.tuning(&"senses").table("ambient")[String(phase)]
	var before: Dictionary = keys[0]
	for key: Dictionary in keys:
		var at: float = key["at"]
		if at >= progress:
			var start: float = before["at"]
			var share: float = inverse_lerp(start, at, progress) if at > start else 0.0
			return _colour(before).lerp(_colour(key), share)
		before = key
	return _colour(before)


## Below ground there is no sky, so the hour does not matter.
static func below() -> Color:
	return Color.html(Content.tuning(&"senses").table("ambient")["below"] as String)


## Exposure that a light of this colour gives.
static func exposure(colour: Color) -> float:
	return clampf(colour.get_luminance(), 0.0, 1.0)


static func _colour(key: Dictionary) -> Color:
	return Color.html(key["colour"] as String)
