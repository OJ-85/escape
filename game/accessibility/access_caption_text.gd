class_name AccessCaptionText
extends RefCounted
## Finds the words for a sound. tools/validate/check_accessibility.py checks with the same rules
## that no sound is forgotten.

const VOICES: Array[String] = ["sfx.infected.", "sfx.humans."]

static var _is_none: Dictionary[StringName, bool] = {}


## Empty for sounds that tell the player nothing new.
static func of(sound: StringName) -> String:
	if not _is_none.has(sound):
		_is_none[sound] = matches(sound, _rules().get("none", {}) as Dictionary)
	if _is_none[sound]:
		return ""
	var own: StringName = StringName("caption." + String(sound).trim_prefix("sfx."))
	if Localization.has_key(own):
		return Localization.text(own)
	if not VOICES.any(func(start: String) -> bool: return String(sound).begins_with(start)):
		return ""
	# The name of an enemy may have an underscore itself, so the action is what comes last.
	var voice: String = String(sound).get_slice(".", 2)
	var cut: int = voice.rfind("_")
	var who: StringName = StringName("caption.who." + voice.left(cut))
	var action: StringName = StringName("caption.do." + voice.substr(cut + 1))
	if not Localization.has_key(who) or not Localization.has_key(action):
		return ""
	return Localization.text(action, {"who": Localization.text(who)})


static func is_alarm(sound: StringName) -> bool:
	return matches(sound, _rules()["alarms"] as Array)


## Whether seeing the place already tells it.
static func is_only_unseen(sound: StringName) -> bool:
	return matches(sound, _rules()["only_unseen"] as Array)


## `patterns` is a list, or a dictionary with the patterns as keys.
static func matches(sound: StringName, patterns: Variant) -> bool:
	for pattern: String in patterns:
		if String(sound).match(pattern):
			return true
	return false


static func _rules() -> Dictionary:
	return Content.tuning(&"accessibility").table("captions")
