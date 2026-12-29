extends ScenarioTest
## Each rescue as the player lives it: the call on the radio, the way there, the conversation
## and the way home. Then the end of the run, for everybody.

## The sandbox of each region.
const SANDBOXES: Dictionary[String, String] = {
	"millrace": "millrace",
	"buffer": "buffer/region",
	"stacks": "stacks/stacks",
	"coldwater": "coldwater",
	"brennock": "brennock",
}
const NEEDS: Dictionary[StringName, StringName] = {
	&"npc.companions.teo": &"item.bandage",
	&"npc.companions.thole": &"item.suppressant",
	&"npc.companions.dahl": &"item.fuel",
	&"npc.companions.rusk": &"item.water_bottle",
	&"npc.companions.imani": &"item.first_aid_kit",
	&"npc.companions.kit": &"item.canned_food",
}
const FINALE: StringName = &"quest.samples.escape_finale"


func after_each() -> void:
	Content.tuning(&"npc").clear_overrides()
	GameClock.reset()
	super()


func _open(scene: String) -> void:
	sandbox = Bot.load_sandbox(scene)
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	await wait_physics_frames(3)


func _system() -> CompanionSystem:
	return CompanionSystem.current(get_tree())


func _is(npc_id: StringName, state: String) -> bool:
	return StoryRules.is_met({"if": "companion", "npc": String(npc_id), "state": state})


func _answer(wanted: String) -> bool:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	for _step: int in 60:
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


## Hears the rest, and says goodbye where an answer is wanted.
func _listen_to_the_end() -> void:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	for _step: int in 200:
		if not stage.is_open():
			break
		var screen: DialogueScreen = stage.screen
		if screen.is_revealed() and not screen.runner.choices.is_empty():
			screen.answer(screen.runner.choices.size() - 1)
		else:
			screen.proceed()
		await wait_physics_frames(2)
	assert_false(stage.is_open(), "the conversation ends")
	await wait_physics_frames(6)


func _rescue(def: CompanionDef) -> void:
	var who: String = String(def.npc).get_slice(".", 2)
	var quest: StringName = StringName("quest.companions." + who)
	var quests: QuestLog = QuestLog.current(get_tree())
	assert_true(quests.start(quest), who)
	var spot: StorySpot = def.find_spot(get_tree())
	assert_not_null(spot, "%s has a place on the map" % who)
	sandbox.player.call(&"place", spot.position + Vector2(0, Units.m(1.4)), spot.level)
	WorldStreamer.current(get_tree()).load_now(spot.position)
	assert_true(
		await bot.wait_until(func() -> bool: return _system().find(def.npc) != null, 5.0), who
	)
	var npc: Npc = _system().find(def.npc)
	var probe: TraversalProbe = TraversalProbe.new(sandbox.player, 11.0)
	assert_true(probe.can_stand(sandbox.player.global_position, spot.level), "room to stand")
	assert_true(await bot.use(npc, 10.0), "spoke with %s" % who)
	await wait_physics_frames(3)
	assert_false(await _answer("companions.%s.give" % who), "not without the thing")
	await _listen_to_the_end()
	assert_true(_is(def.npc, "stranded"))
	InventoryComponent.of(sandbox.player).give(ItemStack.create(NEEDS[def.npc], 1))
	assert_true(await bot.use(npc, 10.0))
	await wait_physics_frames(3)
	assert_true(await _answer("companions.%s.give" % who), who)
	await _listen_to_the_end()
	assert_eq(InventoryComponent.of(sandbox.player).count_of(NEEDS[def.npc]), 0)
	assert_true(_is(def.npc, "follow"), "%s comes along" % who)
	await seconds(1.0)
	assert_eq(quests.stage_of(quest), &"home", who)
	assert_true(await bot.use(npc, 10.0), "talks on the way")
	await wait_physics_frames(3)
	assert_true(await _answer("companions.say.wait"), who)
	await _listen_to_the_end()
	assert_true(_is(def.npc, "wait"))


func test_everybody_can_be_found_and_persuaded() -> void:
	Content.tuning(&"npc").override("unseen_m", 0.0)
	var seen: int = 0
	for def: CompanionDef in CompanionDef.all():
		var region: String = String(def.found["location"] as String).get_slice(".", 1)
		await _open(SANDBOXES[region])
		HealthComponent.of(sandbox.player).invulnerable = true
		await _rescue(def)
		sandbox.free()
		seen += 1
	assert_eq(seen, NEEDS.size())


## Runs a last step to its end with everybody in the given state. Returns the text of the ending.
func _end_run(before: Callable) -> Array[StringName]:
	await _open("escape")
	await seconds(0.5)
	for def: CompanionDef in CompanionDef.all():
		_system().join(def.npc)
	await seconds(1.0)
	await before.call()
	var quests: QuestLog = QuestLog.current(get_tree())
	quests.start(FINALE, true)
	quests.finish_objective(FINALE, &"grate")
	await wait_physics_frames(3)
	quests.finish_objective(FINALE, &"hatch")
	await wait_physics_frames(3)
	assert_eq(quests.state_of(FINALE), QuestLog.COMPLETED)
	Events.progress.ending_reached.emit(&"samples.culvert")
	var texts: Array[StringName] = []
	for slide: EndingSlide in EscapeOutcome.last.slides:
		texts.append(slide.text_key)
	return texts


func test_each_survivor_has_a_place_in_the_epilogue() -> void:
	var texts: Array[StringName] = await _end_run(func() -> void: pass)
	for def: CompanionDef in CompanionDef.all():
		assert_has(EscapeOutcome.last.survivors, def.npc)
		var who: String = String(def.npc).get_slice(".", 2)
		assert_has(texts, StringName("companions.%s.saved" % who))
		assert_does_not_have(texts, StringName("companions.%s.left" % who))
		assert_does_not_have(texts, StringName("companions.%s.dead" % who))


func test_the_epilogue_remembers_the_dead() -> void:
	var texts: Array[StringName] = await _end_run(
		func() -> void:
			for def: CompanionDef in CompanionDef.all():
				Debug.execute("companion %s die" % String(def.npc).trim_prefix("npc."))
			await seconds(1.0)
	)
	for def: CompanionDef in CompanionDef.all():
		var who: String = String(def.npc).get_slice(".", 2)
		assert_does_not_have(EscapeOutcome.last.survivors, def.npc)
		assert_has(texts, StringName("companions.%s.dead" % who))
		assert_does_not_have(texts, StringName("companions.%s.saved" % who))


func test_whoever_was_never_found_is_not_mentioned() -> void:
	await _open("escape")
	Events.progress.ending_reached.emit(&"samples.culvert")
	for slide: EndingSlide in EscapeOutcome.last.slides:
		assert_false(String(slide.text_key).begins_with("companions."), slide.text_key)


func test_a_route_gathers_everybody_for_its_last_step() -> void:
	await _open("escape")
	for def: CompanionDef in CompanionDef.all():
		_system().join(def.npc)
		_system().give_order(def.npc, CompanionState.WAIT)
	sandbox.player.call(&"place", Vector2(300, 100), Layers.Level.STREET)
	StoryRules.apply_all([{"do": "muster_companions", "place": "samples.escape.grate"}])
	await seconds(1.0)
	var spot: StorySpot = StorySpot.find(get_tree(), &"samples.escape.grate")
	for def: CompanionDef in CompanionDef.all():
		var npc: Npc = _system().find(def.npc)
		assert_not_null(npc, def.npc)
		assert_lt(npc.global_position.distance_to(spot.position), Units.m(6.0), def.npc)
