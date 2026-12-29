extends ScenarioTest
## The offer of Deputy Director Strand, what Sayre does after it, and places and people that
## change because of what the player decided.

var quests: QuestLog = null
var _offered: Dictionary[String, bool] = {}


func after_each() -> void:
	Content.tuning(&"npc").clear_overrides()
	EscapeOutcome.last = null
	super()


func _open(which: String) -> void:
	Content.tuning(&"npc").override("unseen_m", 0.0)
	await open_sandbox(which)
	quests = QuestLog.current(get_tree())
	await seconds(0.6)


## Gives the wanted answers where they are offered, and otherwise the last one.
func _talk(dialogue: StringName, wanted: Array[String]) -> void:
	var stage: DialogueStage = DialogueStage.current(get_tree())
	StoryRules.apply_all([{"do": "talk", "dialogue": dialogue}])
	await wait_physics_frames(3)
	assert_true(stage.is_open(), String(dialogue))
	for _step: int in 400:
		if not stage.is_open():
			break
		var choices: Array = stage.screen.runner.choices
		if stage.screen.is_revealed() and not choices.is_empty():
			var pick: int = choices.size() - 1
			for index: int in choices.size():
				_offered[(choices[index] as Dictionary)["text_key"] as String] = true
				if (choices[index] as Dictionary)["text_key"] in wanted:
					pick = index
			stage.screen.answer(pick)
		else:
			stage.screen.proceed()
		await wait_physics_frames(2)
	assert_false(stage.is_open(), "the conversation ends")


func test_refusing_strand_gives_sayre_away() -> void:
	await _open("main_story")
	quests.start(&"quest.main.telephone", true)
	await _talk(
		&"dialogue.main.strand_call",
		["strand.call.a_c2", "strand.call.offer_c2", "strand.call.sure_c2"]
	)
	await seconds(0.6)
	assert_true(quests.has_flag(&"strand.refused"))
	assert_eq(quests.state_of(&"quest.main.telephone"), QuestLog.COMPLETED)
	await _talk(&"dialogue.main.sayre", ["strand.sayre.topic", "strand.sayre.a_c1"])
	assert_true(quests.has_flag(&"strand.sayre_confessed"))
	_offered.clear()
	await _talk(&"dialogue.main.sayre", [])
	assert_false(_offered.has("strand.sayre.topic"), "that is settled")
	assert_true(_offered.has("main.sayre.hub_c1"), "he still helps with Checkpoint 9")
	await _talk(&"dialogue.main.osei", ["strand.osei.topic"])
	assert_true(quests.has_flag(&"strand.osei_knows"))


func test_taking_the_seat_ends_the_run() -> void:
	await _open("main_story")
	var ended: Array[StringName] = []
	Events.progress.ending_reached.connect(
		func(ending: StringName) -> void: ended.append(EndingDef.short(ending)), CONNECT_ONE_SHOT
	)
	await _talk(
		&"dialogue.main.strand_call",
		["strand.call.a_c2", "strand.call.offer_c2", "strand.call.sure_c1"]
	)
	assert_eq(ended, [&"seat"] as Array[StringName])
	assert_gt(EscapeOutcome.last.slides.size(), 4)


func test_the_false_reading_costs_solvay_the_hall() -> void:
	await _open("main_story")
	var people: NpcSystem = NpcSystem.current(get_tree())
	assert_not_null(people.find(&"npc.main.solvay"))
	quests.set_flag(&"main.solvay_taken")
	people.update()
	await seconds(0.6)
	assert_null(people.find(&"npc.main.solvay"))


func test_a_post_is_manned_while_nobody_has_read_the_names() -> void:
	await _open("buffer/region")
	assert_eq(await _guards_of_kestrel(), 1)


func test_a_post_stands_empty_after_the_names_were_read() -> void:
	await _open("buffer/region")
	quests.set_flag(&"buffer.list_aired")
	assert_eq(await _guards_of_kestrel(), 0)


## Goes there from far away and counts those who stand at the marker.
func _guards_of_kestrel() -> int:
	var at: Vector2 = Vector2.INF
	var key: StringName = &""
	for node: Node in sandbox.find_children("*", "MapLocation", true, false):
		var map: MapLocation = node as MapLocation
		for marker: MapMarker in map.markers(&"spawn"):
			if map.location_id == &"location.buffer.post_kestrel" and marker.props.has("unless"):
				at = marker.global_position()
				key = marker.save_id
	HealthComponent.of(sandbox.player).invulnerable = true
	for goal: Vector2 in [at + Vector2(Units.m(150), 0), at]:
		sandbox.player.call(&"place", goal, Layers.Level.STREET)
		WorldStreamer.current(get_tree()).load_now(goal)
		await seconds(1.0)
	var count: int = 0
	for unit: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		if (unit as HumanUnit).saveable.save_id == key and not unit.is_queued_for_deletion():
			count += 1
	return count
