extends ScenarioTest
## The six steps before the escape, in the real regions, and the way from the hatch in Coldwater
## Valley to the ending, with a companion.

const ROUTE: StringName = UnderSystem.ROUTE
const SURVEY: StringName = &"quest.under.survey"
const CHARGES: StringName = &"quest.under.charges"
const LAMPS: StringName = &"quest.under.lamps"
const FINALE: StringName = &"quest.under.finale"
const TEO: StringName = &"npc.companions.teo"

var quests: QuestLog = null
var escape: EscapeSystem = null


func before_each() -> void:
	QuestDef.fixed_place = 0
	# People appear only out of sight, but the bot arrives from nowhere.
	Content.tuning(&"npc").override("unseen_m", 0.0)


func after_each() -> void:
	QuestDef.fixed_place = -1
	super()
	Content.tuning(&"npc").clear_overrides()


func _open(region: String) -> void:
	await open_sandbox(region)
	HealthComponent.of(sandbox.player).invulnerable = true
	quests = QuestLog.current(get_tree())
	escape = EscapeSystem.current(get_tree())
	quests.set_flag(&"main.under_lead")
	escape.refresh()
	assert_eq(escape.state_of(ROUTE), EscapeSystem.KNOWN, "Ruth's hint pins it to the board")
	assert_true(escape.choose(ROUTE))
	quests.refresh()


func _marker(type: StringName, key: String, value: StringName) -> MapMarker:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(type):
			if marker.text(key) == String(value):
				return marker
	return null


func _put(marker: MapMarker) -> void:
	var at: Vector2 = marker.global_position() + Vector2(0, 4)
	WorldStreamer.current(get_tree()).load_now(at)
	sandbox.player.call(&"place", at, marker.level)
	await bot.frames(5)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	await seconds(1.2)


func _talk(npc_id: StringName, wanted: Array[String]) -> void:
	await _put(_marker(&"spawn", "npc", npc_id))
	var person: Npc = NpcSystem.current(get_tree()).find(npc_id)
	assert_not_null(person)
	assert_true(await bot.use(person, 10.0), "reached %s" % npc_id)
	var stage: DialogueStage = DialogueStage.current(get_tree())
	var left: Array[String] = wanted.duplicate()
	for _step: int in 600:
		if not stage.is_open():
			break
		var choices: Array = stage.screen.runner.choices
		if stage.screen.is_revealed() and not choices.is_empty():
			var pick: int = choices.size() - 1
			for index: int in choices.size():
				var key: String = (choices[index] as Dictionary)["text_key"]
				if key in left:
					left.erase(key)
					pick = index
					break
			stage.screen.answer(pick)
		else:
			stage.screen.proceed()
		await bot.frames(2)
	assert_eq(left, [] as Array[String], "everything was offered")
	await seconds(0.6)


func _place(id: StringName) -> StoryPlace:
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		if (node as StoryPlace).place_id == id:
			return node as StoryPlace
	return null


func test_ruth_the_sheet_and_the_dynamo() -> void:
	await _open("coldwater")
	await seconds(1.2)
	assert_eq(quests.stage_of(SURVEY), &"ask")
	await _talk(&"npc.main.lindqvist", ["under.ruth_ask.topic", "under.ruth_ask.yes"])
	assert_eq(quests.stage_of(SURVEY), &"sheet")
	await _put(_marker(&"marker", "id", &"coldwater.company_row.graves"))
	assert_true(await bot.use(_place(&"under.sheet"), 8.0), "dug up the tin")
	await seconds(0.4)
	HeistSystem.current(get_tree()).finish(HeistSystem.WON)
	await seconds(0.6)
	assert_eq(quests.stage_of(SURVEY), &"back")
	await _talk(&"npc.main.lindqvist", ["under.ruth_back.topic", "under.ruth_back.yes"])
	assert_eq(quests.state_of(SURVEY), QuestLog.COMPLETED)
	assert_ne(quests.state_of(LAMPS), QuestLog.ACTIVE, "not past the Deep Choir")
	DenSystem.current(get_tree()).state_of(&"den.coldwater.mine").is_cleared = true
	Debug.execute("give fuel 2")
	await seconds(0.8)
	assert_eq(quests.stage_of(LAMPS), &"dynamo")
	await _put(_marker(&"marker", "id", &"coldwater.mine.gate"))
	assert_true(await bot.use(_place(&"under.dynamo"), 8.0), "the dynamo runs")
	await seconds(0.6)
	assert_eq(quests.state_of(LAMPS), QuestLog.COMPLETED)
	assert_eq(InventoryComponent.of(bot.player).count_of(&"item.fuel"), 0)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.CHOSEN, "the gear is still missing")
	escape.fill_bag(ROUTE)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY)


func test_pike_makes_the_caps() -> void:
	await _open("buffer/region")
	assert_eq(quests.stage_of(CHARGES), &"pike")
	await _talk(&"npc.buffer.pike", ["under.pike_ask.topic", "under.pike_ask.yes"])
	assert_eq(quests.stage_of(CHARGES), &"parts")
	Debug.execute("give electronics 3")
	Debug.execute("give battery 1")
	await _talk(&"npc.buffer.pike", ["under.pike_parts.topic", "under.pike_parts.give"])
	var bag: InventoryComponent = InventoryComponent.of(bot.player)
	assert_eq(bag.count_of(&"item.blasting_cap"), 3)
	assert_eq(quests.stage_of(CHARGES), &"pack")
	# Whoever loses one can get another.
	await _talk(&"npc.buffer.pike", ["under.pike_more.topic", "under.pike_more.give"])
	assert_eq(bag.count_of(&"item.blasting_cap"), 4)
	assert_eq(bag.count_of(&"item.electronics"), 0)
	Debug.execute("give blasting_charge 3")
	assert_eq(escape.pack(ROUTE), 3)
	await seconds(0.6)
	assert_eq(quests.state_of(CHARGES), QuestLog.COMPLETED)


func test_from_the_hatch_in_the_valley_to_the_ending() -> void:
	await _open("coldwater")
	Debug.execute("under ready")
	var companions: CompanionSystem = CompanionSystem.current(get_tree())
	companions.join(TEO)
	assert_true(escape.begin(ROUTE))
	await _put(_marker(&"marker", "id", &"coldwater.mine.gate"))
	var gate: Node2D = null
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		if node is UnderEntrance:
			gate = node as Node2D
	assert_true(await bot.use(gate, 8.0), "climbed down")
	await seconds(1.5)
	var system: UnderSystem = UnderSystem.current(get_tree())
	assert_true(system.is_open())
	assert_eq(quests.stage_of(FINALE), &"first")
	assert_not_null(companions.find(TEO), "Teo came along")
	assert_eq(LevelBody.level_of(companions.find(TEO)), Layers.Level.BELOW)
	var runner: UnderRunner = UnderRunner.new(bot)
	runner.kill_infected()
	for number: int in [1, 2, 3]:
		assert_true(await runner.open_fall(number), "opened fall %d" % number)
		runner.kill_infected()
	watch_signals(Events.progress)
	assert_gt(await runner.run_for_it(), 0.0)
	await seconds(0.3)
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"under"])
	assert_eq(EscapeOutcome.last.survivors, [TEO] as Array[StringName])
