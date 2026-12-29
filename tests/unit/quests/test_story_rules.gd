extends GutTest
## Conditions, and that every rule a file may use exists.


func before_each() -> void:
	Services.save.reset()
	GameClock.reset()
	add_child_autofree(Factions.new())
	add_child_autofree(QuestLog.new())


func test_conditions() -> void:
	var flag: Dictionary = {"if": "flag", "flag": "f"}
	var not_flag: Dictionary = {"if": "flag", "flag": "f", "not": true}
	assert_false(StoryRules.is_met(flag))
	assert_true(StoryRules.is_met(not_flag))
	assert_false(StoryRules.all_met([flag, not_flag]))
	assert_true(StoryRules.is_met({"if": "any", "of": [flag, not_flag]}))
	assert_true(StoryRules.all_met([]))
	GameClock.set_time(3, 23.5)
	assert_true(StoryRules.is_met({"if": "phase", "phase": "night"}))
	assert_true(StoryRules.is_met({"if": "day", "min": 3.0}))
	assert_false(StoryRules.is_met({"if": "day", "max": 2.0}))
	var trust: Dictionary = {"if": "standing", "faction": "faction.holdouts", "at_least": "trusted"}
	assert_false(StoryRules.is_met(trust))
	StoryRules.apply_all([{"do": "reputation", "faction": "faction.holdouts", "amount": 40.0}])
	assert_true(StoryRules.is_met(trust))
	var liked: Dictionary = {"if": "reputation", "faction": "faction.holdouts", "min": 41.0}
	assert_false(StoryRules.is_met(liked))


func test_an_unknown_rule_is_an_error() -> void:
	assert_false(StoryRules.is_met({"if": "moon_is_full"}))
	assert_push_error("moon_is_full")


func test_every_registered_rule_can_be_created() -> void:
	for slot: StringName in [&"story_conditions", &"story_effects"]:
		for entry: ExtensionEntry in Extensions.entries(slot):
			assert_true(entry.create() is StoryRule, entry.id)
	for entry: ExtensionEntry in Extensions.entries(&"quest_objectives"):
		assert_true(entry.create() is QuestObjective, entry.id)
