extends ScenarioTest
## A bot plays acts 2 and 3 in the sandbox, where every place and person of the four regions
## stands on one field. It is carried from one to the next, since the walks belong to the
## regions. After the first thing that goes wrong it does no more.

const WREN: StringName = &"npc.act1.wren"
const CULVERT: StringName = &"route.samples.culvert"

var quests: QuestLog = null
var _seen_talks: Dictionary[StringName, bool] = {}


func before_each() -> void:
	Content.tuning(&"npc").override("unseen_m", 0.0)
	await open_sandbox("main_story")
	quests = QuestLog.current(get_tree())
	StoryEvents.bus().conversation_started.connect(_on_started)
	await seconds(0.6)
	quests.start(&"quest.main.terminal", true)


func after_each() -> void:
	StoryEvents.bus().conversation_started.disconnect(_on_started)
	Content.tuning(&"npc").clear_overrides()
	super()


func _on_started(dialogue_id: StringName) -> void:
	_seen_talks[dialogue_id] = true


# --- What the bot can do


func _beside(thing: Node2D, amount: float = 1.5) -> void:
	bot.player.call(&"place", thing.global_position + Vector2(0, Units.m(0.9)), Layers.Level.STREET)
	await wait_physics_frames(5)
	assert_true(await bot.use(thing, amount), "used %s" % thing.name)


func _visit(place_id: StringName) -> void:
	if is_failing():
		return
	var place: StorySpot = StorySpot.find(get_tree(), place_id)
	bot.player.call(&"place", place.position + Vector2(0, Units.m(1)), Layers.Level.STREET)
	await seconds(0.6)


func _use(place_id: StringName) -> void:
	if is_failing():
		return
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		var place: StoryPlace = node as StoryPlace
		if place.place_id == place_id:
			await _beside(place, place.hold_seconds + 1.5)
	await _say([])


func _talk(npc_id: StringName, wanted: Array[String] = []) -> void:
	if is_failing():
		return
	await _beside(NpcSystem.current(get_tree()).find(npc_id))
	await _say(wanted)


func _call_wren(wanted: Array[String] = []) -> void:
	if is_failing():
		return
	await _beside(sandbox.find_children("*", "NpcRadioSet", true, false)[0] as Node2D)
	await _say(wanted)


## Gives the wanted answers where they are offered, and otherwise the last one.
func _say(wanted: Array[String]) -> void:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	var left: Array[String] = wanted.duplicate()
	for _step: int in 800:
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
		await wait_physics_frames(2)
	assert_false(stage.is_open(), "the conversation ends")
	assert_eq(left, [] as Array[String], "every wanted answer was offered")
	await seconds(0.6)


func _expect(quest: String, stage: String) -> void:
	if not is_failing():
		assert_eq(quests.stage_of(StringName("quest.main." + quest)), StringName(stage), quest)


func _expect_done(quest: String) -> void:
	if not is_failing():
		var state: StringName = quests.state_of(StringName("quest.main." + quest))
		assert_eq(state, QuestLog.COMPLETED, quest)


func _carries(item: StringName) -> int:
	return InventoryComponent.of(bot.player).count_of(item)


func _clock() -> CauterizeClock:
	return EscapeSystem.current(get_tree()).clock


# --- The regions


func _brennock() -> void:
	await _visit(&"brennock.terminal.hall")
	await _talk(&"npc.main.osei")
	_expect("rooftops", "way")
	await _talk(&"npc.main.tran")
	await _use(&"brennock.crash.recorder")
	assert_eq(_carries(&"item.evidence_orders"), 1)
	_expect("date", "play")
	assert_false(_clock().is_known)
	await _call_wren(["main.wren_date.b_c1", "main.wren_date.knew_c1"])
	assert_true(_clock().is_known, "the player knows the date")
	await _talk(&"npc.main.osei", ["main.osei_date.a_c1"])
	_expect("ways", "ask")
	await _talk(&"npc.main.sayre")
	await _talk(&"npc.main.tran")
	_expect("ways", "proof")
	await _talk(&"npc.main.osei")
	await _use(&"brennock.tunnel.switch")
	_expect_done("tunnel")


func _stacks(pays: bool) -> void:
	await _visit(&"stacks.dock.hall")
	await _talk(&"npc.main.brandt")
	_expect("toll", "pay")
	if pays:
		InventoryComponent.of(bot.player).give(ItemStack.create(&"item.fuel", 3))
		await _talk(&"npc.main.brandt")
		assert_eq(_carries(&"item.fuel"), 0, "the toll is paid")
	else:
		await _talk(&"npc.main.brandt", ["main.brandt_pay.a_c1"])
		assert_true(quests.has_flag(&"main.owes_brandt"))
	_expect("toll", "hear")
	await _talk(&"npc.main.brandt")
	_expect("campus", "search")
	_expect("fuel", "ask")
	await _use(&"stacks.campus.lab")
	await _use(&"stacks.campus.archive")
	assert_eq(_carries(&"item.evidence_ledger"), 1)
	await _call_wren(["main.wren_count.ew_c1"])
	_expect("north", "wheel")
	await _talk(&"npc.main.brandt")
	await _use(&"stacks.crossing.gate")
	_expect_done("north")


func _coldwater(breathes: bool, sends: bool) -> void:
	# Someone the Choir would shoot at can still reach the hall.
	Factions.current(get_tree()).change(&"faction.choir", -80)
	await _talk(&"npc.main.lindqvist")
	await seconds(1.0)
	assert_false(Factions.current(get_tree()).is_hostile(&"faction.choir"), "the ribbon helps")
	var load_before: float = MeterComponent.of(bot.player, &"viral_load").value
	var breath: String = "main.aurel_first.solvay_c%d" % (1 if breathes else 2)
	await _talk(&"npc.main.aurel", [breath])
	var gained: float = MeterComponent.of(bot.player, &"viral_load").value - load_before
	assert_almost_eq(gained, 10.0 if breathes else 0.0, 1.0)
	await _talk(&"npc.main.solvay")
	await _use(&"coldwater.solvay.notes")
	await _talk(&"npc.main.solvay", ["main.solvay_tape.a_c%d" % (1 if sends else 2)])
	assert_eq(_carries(&"item.evidence_tape"), 1)
	await _call_wren()
	await _use(&"coldwater.crossing.gate")
	_expect_done("road")


func _buffer(answer: String) -> void:
	await _talk(&"npc.main.hale")
	await _talk(&"npc.main.reyes", ["main.reyes_first.b_c1"])
	assert_true(quests.has_flag(&"main.reyes_ally"))
	await _talk(&"npc.main.wren", [answer])
	await _use(&"buffer.relay.beacon")
	_expect("way_out", "plan")


func _way_out() -> void:
	if is_failing():
		return
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	escape.reveal(CULVERT)
	assert_true(escape.choose(CULVERT))
	await seconds(0.6)
	_expect("way_out", "ready")
	for flag: StringName in [&"samples.escape.survey", &"samples.escape.lookout"]:
		quests.set_flag(flag)
	escape.fill_bag(CULVERT)
	await seconds(0.6)
	_expect("way_out", "go")
	assert_true(escape.begin(CULVERT))
	await seconds(0.6)
	_expect_done("way_out")


# --- The story


func test_a_bot_plays_acts_two_and_three() -> void:
	await _brennock()
	await _stacks(true)
	# The train is beside the way, and can wait until the player comes back.
	await _talk(&"npc.main.kowal")
	await _use(&"stacks.yard.fuel")
	assert_eq(_clock().delay_days(), 4)
	await _talk(&"npc.main.kowal")
	_expect_done("fuel")
	await _coldwater(true, true)
	assert_eq(_clock().delay_days(), 7)
	await _buffer("main.wren_face.why_c1")
	assert_eq(_clock().delay_days(), 10)
	assert_true(quests.has_flag(&"main.wren_ally"))
	await _way_out()


func test_the_other_answers_lead_on_as_well() -> void:
	await _brennock()
	await _stacks(false)
	await _coldwater(false, false)
	await _buffer("main.wren_face.why_c3")
	assert_eq(_clock().delay_days(), 3, "only the beacon")
	assert_true(quests.has_flag(&"act1.wren_trust"), "the Signal route stays open")
	_expect("fuel", "ask")
	# Every named person has something to say between the quests.
	for npc_id: StringName in [&"npc.main.osei", &"npc.main.tran", &"npc.main.sayre"]:
		await _talk(npc_id)
	for npc_id: StringName in [&"npc.main.brandt", &"npc.main.lindqvist", &"npc.main.aurel"]:
		await _talk(npc_id)
	for npc_id: StringName in [&"npc.main.solvay", &"npc.main.hale", &"npc.main.reyes"]:
		await _talk(npc_id)
	await _talk(&"npc.main.wren")
	await _call_wren(["main.wren.hub_c1", "main.wren.hub_c4"])
	assert_true(_seen_talks.has(&"dialogue.main.wren"))


func test_the_story_goes_on_after_loading() -> void:
	await _brennock()
	assert_true(Services.save.save_game(&"tunnel"))
	Services.save.reset()
	assert_true(Services.save.load_game(&"tunnel"))
	await seconds(0.6)
	_expect("toll", "dock")
	assert_true(_clock().is_known)
	await _stacks(true)
