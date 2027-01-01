extends ScenarioTest


func test_the_log_only_lists_papers_in_the_bag() -> void:
	await open_sandbox("quests")
	var bag := InventoryComponent.of(bot.player)
	bag.give(ItemStack.create(&"item.evidence_ledger", 1))
	await press(&"journal")
	await wait_physics_frames(4)
	var layer := sandbox.world.get_node("QuestJournal") as QuestJournalLayer
	var book := layer.screen.find_children("*", "QuestJournal", true, false)[0] as QuestJournal
	var sheet: Button
	for entry: Node in book._list.get_children():
		if entry is Button:
			var option := entry as Button
			assert_ne(option.text, "main.item.tape.name")
			if option.text == "main.item.ledger.name":
				sheet = option
	assert_not_null(sheet)
	sheet.grab_focus()
	await wait_physics_frames(4)
	assert_true(sheet.has_focus())
	assert_eq((book._detail.get_child(0) as Label).text, "main.item.ledger.name")
	assert_eq(bag.count_of(&"item.evidence_ledger"), 1)
	book._show_factions()
	assert_eq(book._detail.find_children("*", "TextureRect", true, false).size(), 4)
