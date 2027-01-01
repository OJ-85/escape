extends GutTest


func test_every_level_has_two_distinct_stamps_and_a_single_join() -> void:
	for tree: StringName in ProgressionSystem.TREES:
		for level: int in range(1, ProgressionSystem.level_costs().size() + 1):
			var pair := PerkDef.at(tree, level)
			assert_eq(pair.size(), 2)
			for perk: PerkDef in pair:
				assert_true(Assets.has(StringName(String(perk.id).replace("perk.", "icon.perks."))))
			var fork := SkillFork.new(tree, level, false, level == 10)
			fork.pair(Button.new(), Button.new())
			add_child_autofree(fork)
			assert_eq(fork.get_child_count(), 3)
			assert_eq((fork.get_child(1) as Label).text, str(level))
			assert_eq(fork.taken, -1)
