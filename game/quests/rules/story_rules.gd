class_name StoryRules
extends RefCounted
## The conditions and effects that quests, conversations and schedules share.
##
## A condition is `{"if": "flag", "flag": "wren.answered"}`, and `"not": true` turns it round.
## An effect is `{"do": "give_item", "item": "item.tape", "count": 2}`. The words after "if"
## and "do" are entries of the slots `story_conditions` and `story_effects`.

const CONDITIONS: StringName = &"story_conditions"
const EFFECTS: StringName = &"story_effects"

static var _rules: Dictionary[String, StoryRule] = {}


static func all_met(conditions: Array) -> bool:
	for condition: Dictionary in conditions:
		if not is_met(condition):
			return false
	return true


static func is_met(condition: Dictionary) -> bool:
	var id: StringName = StringName(condition["if"] as String)
	var rule: StoryRule = _find(CONDITIONS, id)
	if rule == null:
		return false
	return rule.is_met(id, condition) != (condition.get("not", false) as bool)


static func apply_all(effects: Array) -> void:
	for effect: Dictionary in effects:
		var id: StringName = StringName(effect["do"] as String)
		var rule: StoryRule = _find(EFFECTS, id)
		if rule != null:
			rule.apply(id, effect)


static func _find(slot: StringName, id: StringName) -> StoryRule:
	var key: String = "%s/%s" % [slot, id]
	if not _rules.has(key):
		var entry: ExtensionEntry = Extensions.pick(slot, id)
		if entry == null:
			push_error("Nothing is registered as %s in %s" % [id, slot])
			return null
		_rules[key] = entry.create() as StoryRule
	return _rules[key]
