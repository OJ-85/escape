class_name PostGrade
extends RefCounted
## One look of the whole screen, from content/tuning/art.json under post.grades.

const FIELDS: Array[StringName] = [
	&"exposure", &"contrast", &"saturation", &"shadows", &"highlights", &"vignette", &"grain"
]

var exposure: float = 1.0
var contrast: float = 1.0
var saturation: float = 1.0
## Colour factors for the dark and the bright end.
var shadows: Vector3 = Vector3.ONE
var highlights: Vector3 = Vector3.ONE
var vignette: float = 0.0
var grain: float = 0.0


static func names() -> PackedStringArray:
	return PackedStringArray(Content.tuning(&"art").table("post.grades").keys())


static func exists(grade: StringName) -> bool:
	return String(grade) in names()


static func tuned(grade: StringName) -> PostGrade:
	var result: PostGrade = PostGrade.new()
	var data: Dictionary = Content.tuning(&"art").table("post.grades.%s" % grade)
	for field: StringName in FIELDS:
		var value: Variant = data.get(String(field), result.get(field))
		if value is Array:
			value = _factors(value as Array)
		result.set(field, value)
	return result


## The look at this moment: each phase holds, then turns into the next one.
static func by_clock() -> PostGrade:
	var next: Dictionary[StringName, StringName] = {
		GameClock.DAWN: GameClock.DAY,
		GameClock.DAY: GameClock.DUSK,
		GameClock.DUSK: GameClock.NIGHT,
		GameClock.NIGHT: GameClock.DAWN,
	}
	var phase: StringName = GameClock.phase()
	# Day and night are long, so they only turn in their last tenth.
	var is_long: bool = phase == GameClock.DAY or phase == GameClock.NIGHT
	var share: float = smoothstep(0.9 if is_long else 0.3, 1.0, GameClock.phase_progress())
	var result := tuned(phase).blend(tuned(next[phase]), share)
	# Cool the sunlit edges at first light and warm them in the afternoon.
	# This continuous curve crosses midnight without a step or a change to exposure.
	var warmth := sin((GameClock.hour() - 12.0) * TAU / 24.0)
	result.highlights *= Vector3.ONE + Vector3(.026, -.007, -.032) * warmth
	return result


## The same look with the tone of a region over it, from `post.regions`. The tones change colour
## and hardly any brightness, because how light a place is tells the player what can be seen.
func toned(region: StringName) -> PostGrade:
	var word: String = String(region).trim_prefix("region.")
	var tones: Dictionary = Content.tuning(&"art").table("post.regions")
	if not tones.has(word):
		return self
	var tone: Dictionary = tones[word]
	var result: PostGrade = blend(self, 0.0)
	result.saturation *= tone["saturation"] as float
	result.shadows *= _factors(tone["shadows"] as Array)
	result.highlights *= _factors(tone["highlights"] as Array)
	return result


func blend(other: PostGrade, share: float) -> PostGrade:
	var result: PostGrade = PostGrade.new()
	for field: StringName in FIELDS:
		result.set(field, lerp(get(field), other.get(field), share))
	return result


static func _factors(numbers: Array) -> Vector3:
	return Vector3(numbers[0] as float, numbers[1] as float, numbers[2] as float)
