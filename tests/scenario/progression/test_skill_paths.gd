extends ScenarioTest


func test_all_branches_scroll_together_and_describe_the_focused_choice() -> void:
	await open_sandbox("progression/progression")
	sandbox.call("golden_setup", {"page": true, "commands": ["perk long_wind", "skill agility 4"]})
	await wait_physics_frames(5)
	var page := get_tree().root.find_children("*", "SkillsPage", true, false)[0] as SkillsPage
	var first := page.card_of(&"perk.long_wind")
	var fork := first.get_parent() as SkillFork
	assert_eq(fork.taken, 0)
	assert_eq(first.find_valid_focus_neighbor(SIDE_RIGHT), page.card_of(&"perk.soft_steps"))
	assert_eq(page._cards.size(), 60)
	var scroll := page.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	var reached: Dictionary = {}
	for depth: int in ProgressionSystem.level_costs().size():
		var previous: Button = null
		for tree: StringName in ProgressionSystem.TREES:
			for perk: PerkDef in PerkDef.at(tree, depth + 1):
				var card := page.card_of(perk.id)
				var stamp := card.find_children("*", "TextureRect", true, false)[0] as TextureRect
				assert_false(reached.has(stamp.texture))
				reached[stamp.texture] = true
				if previous != null:
					assert_eq(previous.find_valid_focus_neighbor(SIDE_RIGHT), card)
				previous = card
				card.grab_focus()
				await wait_physics_frames(2)
				assert_eq(page._effect.text, tr(perk.desc_key))
				assert_true(
					scroll.get_global_rect().encloses(card.get_global_rect()), String(perk.id)
				)
		if depth < 9:
			var below := PerkDef.at(ProgressionSystem.WITS, depth + 2)[1]
			assert_eq(previous.find_valid_focus_neighbor(SIDE_BOTTOM), page.card_of(below.id))
	assert_gt(scroll.scroll_vertical, 0)
	assert_true(page._status.text.contains("10"))
	await bot.press(&"pause")
