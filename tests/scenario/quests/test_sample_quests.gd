extends ScenarioTest
## A bot takes every sample job from Mae and finishes it, one of each objective type.

const MAE: StringName = &"npc.samples.mae"
const ABEL: StringName = &"npc.samples.abel"

var quests: QuestLog = null


func before_each() -> void:
	Content.tuning(&"npc").override("unseen_m", 0.0)
	await open_sandbox("quests")
	quests = QuestLog.current(get_tree())
	await seconds(0.6)


func after_each() -> void:
	Content.tuning(&"npc").clear_overrides()
	super()


func _person(npc_id: StringName) -> Npc:
	return NpcSystem.current(get_tree()).find(npc_id)


func _place(node_name: String) -> Node2D:
	return sandbox.find_child(node_name, true, false) as Node2D


## Goes to someone, gives the answers in order, and says goodbye.
func _talk(npc_id: StringName, answers: Array[String]) -> void:
	assert_true(await bot.use(_person(npc_id)), "reached %s" % npc_id)
	var stage: DialogueStage = DialogueStage.current(get_tree())
	await wait_physics_frames(3)
	for wanted: String in answers + (["dialogue.samples.bye"] as Array[String]):
		assert_true(await _answer(stage, wanted), wanted)
	await wait_physics_frames(6)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING, "the conversation is over")


func _answer(stage: DialogueStage, wanted: String) -> bool:
	for _step: int in 40:
		if not stage.is_open():
			return false
		var screen: DialogueScreen = stage.screen
		for index: int in screen.runner.choices.size():
			if screen.runner.choices[index]["text_key"] == wanted and screen.is_revealed():
				screen.answer(index)
				return true
		screen.proceed()
		await wait_physics_frames(2)
	return false


func _take_job(job: String) -> void:
	await _talk(MAE, ["dialogue.samples.job.%s.ask" % job, "dialogue.samples.accept"])
	assert_eq(quests.state_of(_id(job)), QuestLog.ACTIVE, job)


func _expect_done(job: String) -> void:
	await seconds(0.5)
	assert_eq(quests.state_of(_id(job)), QuestLog.COMPLETED, job)


func _id(job: String) -> StringName:
	return StringName("quest.samples." + job)


func test_a_bot_completes_a_quest_of_every_objective_type() -> void:
	await _take_job("talk")
	await _talk(ABEL, [])
	await _expect_done("talk")

	await _take_job("collect")
	for node: Node in sandbox.find_children("*", "ItemPickup", true, false):
		assert_true(await bot.use(node as Node2D))
	await _expect_done("collect")

	await _take_job("deliver")
	await _talk(ABEL, [])
	await _expect_done("deliver")
	var act := _person(ABEL).activity
	assert_eq(act.resident.key, &"hand_over")
	assert_eq(act.visitor.key, &"hand_over")
	assert_eq(InventoryComponent.of(bot.player).count_of(&"item.tape"), 0)

	await _take_job("reach")
	assert_true(await bot.go_to(StorySpot.find(get_tree(), &"samples.dock").position))
	await _expect_done("reach")

	await _take_job("interact")
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		if (node as StoryPlace).place_id == &"samples.pump":
			assert_true(await bot.use(node as Node2D))
	await _expect_done("interact")

	await _take_job("kill")
	var inventory: InventoryComponent = InventoryComponent.of(bot.player)
	for index: int in inventory.backpack.size():
		var stack: ItemStack = inventory.backpack.at(index)
		if stack != null and stack.item_id == &"item.fire_axe":
			inventory.equip(inventory.backpack, index)
			break
	var husk: Node2D = get_tree().get_first_node_in_group(Groups.INFECTED) as Node2D
	assert_true(await bot.go_to_node(husk, 64.0))
	assert_true(await bot.fight(husk))
	await _expect_done("kill")

	await _take_job("survive")
	await _talk(MAE, ["dialogue.samples.wait.ask"])
	await _expect_done("survive")

	await _take_job("craft")
	assert_true(await bot.use(_place("Bench")))
	await _expect_done("craft")

	await _take_job("use")
	for index: int in inventory.backpack.size():
		var stack: ItemStack = inventory.backpack.at(index)
		if stack != null and stack.item_id == &"item.suppressant":
			assert_true(inventory.use(inventory.backpack, index))
			break
	await _expect_done("use")

	await _take_job("claim")
	assert_true(await bot.use(_place("Fire")))
	await _expect_done("claim")

	await _take_job("meet")
	await _talk(ABEL, ["dialogue.samples.vouch.ask"])
	await _expect_done("meet")
	assert_true(NpcRadio.current(get_tree()).is_busy(), "the reward is a message")
	_check_save()


func _check_save() -> void:
	var reputation: int = Factions.current(get_tree()).reputation(&"faction.holdouts")
	assert_true(Services.save.save_game(&"all_done"))
	Services.save.reset()
	Factions.current(get_tree()).change(&"faction.holdouts", -20)
	assert_true(Services.save.load_game(&"all_done"))
	assert_eq(quests.ended().size(), 11)
	assert_eq(Factions.current(get_tree()).reputation(&"faction.holdouts"), reputation)


func test_the_journal_opens_shows_and_closes() -> void:
	quests.start(&"quest.samples.reach")
	quests.start(&"quest.samples.survive")
	assert_eq(quests.tracked, &"quest.samples.reach")
	await press(&"journal")
	var layer: QuestJournalLayer = _place_layer()
	assert_true(layer.is_open())
	assert_eq(GameFlow.state, GameFlow.State.PAUSED)
	await wait_physics_frames(3)
	# The newest quest is on top and has the focus.
	(get_viewport().gui_get_focus_owner() as Button).pressed.emit()
	assert_eq(quests.tracked, &"quest.samples.survive")
	var event: InputEventAction = InputEventAction.new()
	event.action = &"journal"
	event.pressed = true
	Input.parse_input_event(event)
	await wait_physics_frames(3)
	assert_false(layer.is_open())
	event = event.duplicate() as InputEventAction
	event.pressed = false
	Input.parse_input_event(event)
	await wait_physics_frames(3)
	assert_eq(GameFlow.state, GameFlow.State.PLAYING)


func _place_layer() -> QuestJournalLayer:
	return sandbox.world.get_node("QuestJournal") as QuestJournalLayer


func test_a_quest_item_finds_room_in_a_full_backpack() -> void:
	var carried: InventoryComponent = InventoryComponent.of(bot.player)
	while carried.backpack.first_empty() >= 0:
		carried.backpack.add(ItemStack.create(&"item.crossbow", 1))
	StoryRules.apply_all([{"do": "give_item", "item": "item.courier_bag", "count": 1}])
	assert_eq(carried.count_of(&"item.courier_bag"), 1)
	await wait_physics_frames(2)
	assert_not_null(
		sandbox.find_children("*", "ItemPickup", true, false)[0], "the rest is not lost"
	)
