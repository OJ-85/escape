class_name EndingSlide
extends RefCounted
## One page of an epilogue, and when it is shown.

var text_key: StringName = &""
var image: StringName = &""
var mood: StringName = &"dark"

var _data: Dictionary = {}


static func from_dict(data: Dictionary) -> EndingSlide:
	var slide: EndingSlide = EndingSlide.new()
	slide.text_key = StringName(data["text_key"] as String)
	slide.image = StringName(data.get("image", "") as String)
	slide.mood = StringName(data.get("mood", "dark") as String)
	slide._data = data
	return slide


## What the slide does not mention does not matter to it.
func fits(outcome: EscapeOutcome) -> bool:
	if _data.has("carrier") and (_data["carrier"] as bool) != outcome.is_carrier:
		return false
	if _data.has("cauterize") and String(outcome.cauterize) not in (_data["cauterize"] as Array):
		return false
	if _data.has("survivor"):
		if StringName(_data["survivor"] as String) not in outcome.survivors:
			return false
	var saved: float = outcome.survivors.size()
	if saved < (_data.get("survivors_min", 0.0) as float):
		return false
	if saved > (_data.get("survivors_max", INF) as float):
		return false
	return StoryRules.all_met(_data.get("when", []) as Array)
