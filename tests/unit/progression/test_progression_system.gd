extends GutTest
## Experience, levels, the choice of perks and saving.

var _system: ProgressionSystem = null


func before_each() -> void:
	Services.save.reset()
	GameClock.set_time(1, 12.0)
	_system = ProgressionSystem.new()
	add_child_autofree(_system)


func after_each() -> void:
	Services.save.reset()
	GameClock.reset()


func _total(levels: int) -> float:
	var total: float = 0.0
	for cost: float in ProgressionSystem.level_costs().slice(0, levels):
		total += cost
	return total


func test_levels_match_the_costs_in_the_data_file() -> void:
	var costs: Array[float] = ProgressionSystem.level_costs()
	assert_eq(costs.size(), 10)
	for level: int in range(1, costs.size() + 1):
		assert_eq(ProgressionSystem.level_at(_total(level) - 0.5), level - 1)
		assert_eq(ProgressionSystem.level_at(_total(level)), level)
		if level > 1:
			assert_gt(costs[level - 1], costs[level - 2], "each level costs more")
	assert_eq(ProgressionSystem.level_at(_total(10) * 5.0), 10, "there is a last level")


func test_every_level_that_is_passed_is_announced_once() -> void:
	watch_signals(Events.progress)
	_system.add_experience(&"force", _total(3))
	assert_signal_emit_count(Events.progress, "skill_level_reached", 3)
	_system.add_experience(&"force", 1.0)
	assert_signal_emit_count(Events.progress, "skill_level_reached", 3)
	assert_eq(_system.progress_in(&"force"), Vector2(1.0, ProgressionSystem.level_costs()[3]))
	assert_eq(_system.level_of(&"wits"), 0)


func test_the_night_doubles_what_is_learned() -> void:
	Events.progress.experience_gained.emit(&"agility", 10.0)
	assert_eq(_system.experience_in(&"agility"), 10.0)
	GameClock.set_time(1, 23.5)
	Events.progress.experience_gained.emit(&"agility", 10.0)
	assert_eq(_system.experience_in(&"agility"), 30.0)


func test_one_perk_of_each_level_and_not_before_it() -> void:
	assert_false(_system.take_perk(&"perk.long_wind"))
	assert_eq(_system.problem_with(PerkDef.by_id(&"perk.long_wind")), &"progression.refused.locked")
	_system.add_experience(&"agility", _total(1))
	assert_true(_system.take_perk(&"perk.long_wind"))
	assert_false(_system.take_perk(&"perk.long_wind"))
	assert_false(_system.take_perk(&"perk.soft_steps"), "the other one is gone")
	assert_false(_system.take_perk(&"perk.long_jump"), "that needs level 4")
	assert_eq(_system.perks().size(), 1)


func test_starter_perks_come_in_pairs_and_all_do_something() -> void:
	var perks: Array[ContentDef] = Content.registry(PerkDef.KIND).all()
	assert_gte(perks.size(), 12)
	for def: ContentDef in perks:
		var perk: PerkDef = def as PerkDef
		assert_eq(PerkDef.at(perk.tree, perk.level).size(), 2, String(perk.id))
		assert_false(perk.effects.is_empty() and perk.tuning.is_empty(), String(perk.id))
		for path: String in perk.tuning:
			# A wrong name raises an error, which fails the test.
			Content.tuning(StringName(path.get_slice(".", 0))).number(
				path.substr(path.find(".") + 1)
			)


func test_a_save_restores_everything() -> void:
	_system.add_experience(&"wits", _total(4) + 7.0)
	_system.take_perk(&"perk.steady_hands")
	_system.sources.load_state(["test.shelf"])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_system.save_state()))
	_system.add_experience(&"force", 500.0)
	_system.take_perk(&"perk.caretaker")
	_system.load_state(saved)
	assert_eq(_system.level_of(&"wits"), 4)
	assert_eq(_system.level_of(&"force"), 0)
	assert_true(_system.has_perk(&"perk.steady_hands"))
	assert_false(_system.has_perk(&"perk.caretaker"))
	assert_eq(_system.sources.save_state(), ["test.shelf"])


func test_story_rules_read_and_reward() -> void:
	var at_least_one: Dictionary = {"if": "skill", "tree": "wits", "min": 1.0}
	assert_false(StoryRules.is_met(at_least_one))
	StoryRules.apply_all([{"do": "experience", "tree": "wits", "amount": _total(1)}])
	assert_true(StoryRules.is_met(at_least_one))
	assert_false(StoryRules.is_met({"if": "perk", "perk": "perk.deep_pockets"}))
	_system.take_perk(&"perk.deep_pockets")
	assert_true(StoryRules.is_met({"if": "perk", "perk": "perk.deep_pockets"}))
