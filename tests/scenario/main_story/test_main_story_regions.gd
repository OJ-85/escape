extends RegionStoryTest
## A bot plays the main story in the real regions that are in the game.

const WREN: StringName = &"npc.act1.wren"


func _call_wren(wanted: Array[String] = []) -> void:
	var marker: MapMarker = null if is_failing() else _marker(&"marker", "radio", WREN)
	if marker == null:
		return
	await _put(marker)
	for node: Node in get_tree().current_scene.find_children("*", "NpcRadioSet", true, false):
		var radio: Node2D = node as Node2D
		if radio.global_position.distance_to(marker.global_position()) < 8.0:
			assert_true(await _use_near(radio, marker, 0.0), "the radio answers")
			await _say(wanted)
			return
	fail_test("the radio is not loaded")


func _expect(quest: String, stage: String) -> void:
	if not is_failing():
		assert_eq(_quests.stage_of(StringName("quest.main." + quest)), StringName(stage), quest)


## Nobody armed may see the player where the story makes them stand still.
func _expect_unseen(where: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		assert_lt((node as HumanUnit).senses.awareness, 1.0, "%s: %s" % [where, node.name])


# --- The regions


func test_from_brennock_to_the_way_out() -> void:
	await _open(&"region.brennock")
	await _brennock()
	await _cross(&"crossing.brennock_stacks", &"region.stacks")
	await _stacks()
	await _cross(&"crossing.stacks_coldwater", &"region.coldwater")
	await _coldwater()
	await _cross(&"crossing.coldwater_buffer", &"region.buffer")
	await _buffer()


func _brennock() -> void:
	# Arriving is enough to begin. Nobody has to hand the player this quest.
	assert_eq(_quests.state_of(&"quest.main.terminal"), QuestLog.ACTIVE)
	await _put(_marker(&"marker", "id", &"brennock.terminal.hall"))
	await _talk(&"npc.main.osei")
	_expect("rooftops", "way")
	await _talk(&"npc.main.tran")
	await _use(&"brennock.crash.recorder")
	_expect("date", "play")
	await _call_wren(["main.wren_date.b_c1", "main.wren_date.knew_c1"])
	await _talk(&"npc.main.osei", ["main.osei_date.a_c1"])
	_expect("ways", "ask")
	await _talk(&"npc.main.sayre")
	await _talk(&"npc.main.tran")
	_expect("ways", "proof")
	await _talk(&"npc.main.osei")
	await _use(&"brennock.tunnel.switch")


func _coldwater() -> void:
	if is_failing():
		return
	assert_eq(_quests.state_of(&"quest.main.air_coldwater_in"), QuestLog.COMPLETED, "Wren calls")
	# The worst case: helping the Holdouts has made the Choir an enemy.
	Factions.current(get_tree()).change(&"faction.choir", -80)
	await _talk(&"npc.main.lindqvist")
	_expect("choir", "hall")
	assert_false(Factions.current(get_tree()).is_hostile(&"faction.choir"), "the ribbon helps")
	await _talk(&"npc.main.aurel", ["main.aurel_first.solvay_c2"])
	_expect_unseen("Aurel")
	_expect("doctor", "talk")
	await _talk(&"npc.main.solvay")
	_expect_unseen("Solvay")
	await _use(&"coldwater.solvay.notes")
	await _talk(&"npc.main.solvay", ["main.solvay_tape.a_c1"])
	assert_eq(EscapeSystem.current(get_tree()).clock.delay_days(), 6, "the most there is")
	await _call_wren()
	_expect("road", "gate")
	await _use(&"coldwater.crossing.gate")


func _buffer() -> void:
	if is_failing():
		return
	assert_eq(_quests.state_of(&"quest.main.air_buffer_in"), QuestLog.COMPLETED, "Wren calls")
	await _talk(&"npc.main.hale")
	_expect_unseen("Hale")
	_expect("line", "reyes")
	await _talk(&"npc.main.reyes", ["main.reyes_first.b_c1"])
	_expect_unseen("Reyes")
	_expect("wren", "meet")
	await _talk(&"npc.main.wren", ["main.wren_face.why_c1"])
	_expect_unseen("Wren")
	_expect("wren", "beacon")
	await _use(&"buffer.relay.beacon")
	_expect_unseen("the beacon")
	assert_eq(EscapeSystem.current(get_tree()).clock.delay_days(), 6)
	_expect("way_out", "plan")
	await _call_wren(["main.wren.hub_c1"])


func _stacks() -> void:
	assert_eq(_quests.state_of(&"quest.main.air_stacks_in"), QuestLog.COMPLETED, "Wren calls")
	await _put(_marker(&"marker", "id", &"stacks.dock.hall"))
	_expect("toll", "brandt")
	await _talk(&"npc.main.brandt")
	_expect("toll", "pay")
	InventoryComponent.of(_bot.player).give(ItemStack.create(&"item.fuel", 3))
	await _talk(&"npc.main.brandt")
	_expect("toll", "hear")
	await _talk(&"npc.main.brandt")
	_expect("campus", "search")
	await _use(&"stacks.campus.archive")
	_expect_unseen("the archive")
	await _use(&"stacks.campus.lab")
	_expect_unseen("the laboratory")
	_expect("campus", "call")
	await _talk(&"npc.main.kowal")
	_expect("fuel", "drain")
	await _use(&"stacks.yard.fuel")
	assert_eq(EscapeSystem.current(get_tree()).clock.delay_days(), 4)
	await _talk(&"npc.main.kowal")
	await _call_wren(["main.wren_count.ew_c2"])
	_expect("north", "wheel")
	await _talk(&"npc.main.brandt")
	await _use(&"stacks.crossing.gate")
