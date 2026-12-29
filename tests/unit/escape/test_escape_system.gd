extends GutTest
## Routes from hidden to done: requirements, the bag, the last step and saving.

const ROUTE: StringName = &"route.test.a"
const OTHER: StringName = &"route.test.b"
const FINALE: StringName = &"quest.test.finale"

var quests: QuestLog = null
var escape: EscapeSystem = null
var inventory: InventoryComponent = null


func before_each() -> void:
	Services.save.reset()
	GameClock.reset()
	_define()
	var player: Node2D = ComponentFixture.entity()
	player.add_to_group(Groups.PLAYER)
	inventory = InventoryComponent.new()
	player.add_child(inventory)
	add_child_autofree(player)
	quests = add_child_autofree(QuestLog.new()) as QuestLog
	escape = add_child_autofree(EscapeSystem.new()) as EscapeSystem
	escape.refresh()
	watch_signals(Events.progress)


func _flag(flag: String) -> Array:
	return [{"if": "flag", "flag": flag}]


func _define() -> void:
	var needs: Array = [
		{"id": "tape", "kind": "gear", "text_key": "x", "item": "item.tape", "count": 3},
		{"id": "map", "kind": "knowledge", "text_key": "x", "when": _flag("map")}
	]
	for id: StringName in [ROUTE, OTHER]:
		var def: RouteDef = RouteDef.new()
		def.populate(
			{
				"id": String(id),
				"name_key": "x",
				"known_when": _flag("known"),
				"closed_when": _flag("closed"),
				"finale": String(FINALE if id == ROUTE else &"quest.test.none"),
				"ending": "ending.ash",
				"requirements": needs
			}
		)
		Content.registry(RouteDef.KIND).add(def)
	var quest: QuestDef = QuestDef.new()
	var goal: Dictionary = {"id": "g", "type": "meet", "text_key": "x", "when": _flag("out")}
	quest.populate(
		{
			"id": String(FINALE),
			"title_key": "x",
			"auto_start": true,
			"repeat_after_hours": 0,
			"requires": [{"if": "route", "route": String(ROUTE), "state": "underway"}],
			"on_complete": [{"do": "stop_cauterize"}],
			"stages": [{"id": "s", "objectives": [goal]}]
		}
	)
	Content.quests.add(quest)


func _raise(flag: StringName) -> void:
	quests.set_flag(flag)
	escape.refresh()


func _make_ready() -> void:
	_raise(&"known")
	_raise(&"map")
	escape.choose(ROUTE)
	inventory.give(ItemStack.create(&"item.tape", 3))
	escape.pack(ROUTE)


func test_a_route_shows_up_and_stays() -> void:
	assert_eq(escape.state_of(ROUTE), EscapeSystem.HIDDEN)
	assert_false(escape.choose(ROUTE))
	_raise(&"known")
	assert_eq(escape.state_of(ROUTE), EscapeSystem.KNOWN)
	assert_signal_emitted_with_parameters(Events.progress, "route_changed", [ROUTE, &"known"], 0)
	quests.set_flag(&"known", false)
	escape.refresh()
	assert_eq(escape.state_of(ROUTE), EscapeSystem.KNOWN)


func test_it_is_ready_when_every_requirement_is_met() -> void:
	_raise(&"known")
	assert_true(escape.choose(ROUTE))
	assert_eq(escape.state_of(ROUTE), EscapeSystem.CHOSEN)
	inventory.give(ItemStack.create(&"item.tape", 2))
	assert_eq(escape.packable(ROUTE), 2)
	assert_eq(escape.pack(ROUTE), 2)
	assert_eq(inventory.count_of(&"item.tape"), 0)
	inventory.give(ItemStack.create(&"item.tape", 4))
	assert_eq(escape.pack(ROUTE), 1, "no more than it needs")
	assert_eq(inventory.count_of(&"item.tape"), 3)
	assert_false(escape.begin(ROUTE), "the map is missing")
	_raise(&"map")
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY)


func test_changing_the_plan_keeps_the_bag_until_it_is_emptied() -> void:
	_make_ready()
	assert_true(escape.choose(OTHER))
	assert_eq(escape.state_of(ROUTE), EscapeSystem.KNOWN)
	assert_true(escape.has_packed(ROUTE))
	assert_false(escape.has_packed(OTHER))
	escape.unpack(ROUTE)
	assert_false(escape.has_packed(ROUTE))
	assert_eq(inventory.count_of(&"item.tape"), 3)


func test_a_closed_route_cannot_be_taken() -> void:
	_make_ready()
	_raise(&"closed")
	assert_eq(escape.state_of(ROUTE), EscapeSystem.CLOSED)
	assert_false(escape.begin(ROUTE))
	quests.set_flag(&"closed", false)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY)


func test_the_last_step_leads_to_the_ending() -> void:
	_make_ready()
	assert_true(escape.begin(ROUTE))
	assert_eq(escape.state_of(ROUTE), EscapeSystem.UNDERWAY)
	assert_eq(quests.state_of(FINALE), QuestLog.ACTIVE)
	assert_false(escape.choose(OTHER), "too late to change the plan")
	quests.set_flag(&"out")
	quests.refresh()
	assert_eq(escape.state_of(ROUTE), EscapeSystem.DONE)
	await wait_process_frames(2)
	assert_signal_emit_count(Events.progress, "ending_reached", 1)
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"ash"])
	assert_eq(EscapeOutcome.last.cauterize, CauterizeClock.STOPPED, "effects of the quest count")


func _ends() -> int:
	return get_signal_emit_count(Events.progress, "ending_reached")


func test_the_strike_waits_for_a_finale_that_is_under_way() -> void:
	watch_signals(Events.ui)
	_make_ready()
	GameClock.set_time(30, 20.0)
	escape.begin(ROUTE)
	GameClock.advance(3.0 * 60.0)
	await wait_process_frames(2)
	assert_eq(_ends(), 0)
	assert_signal_emitted(Events.ui, "subtitle_requested", "the player hears that it has begun")
	GameClock.advance(30.0 * 60.0)
	assert_eq(_ends(), 0, "the night and the day after can be used")
	GameClock.advance(5.0 * 60.0)
	assert_eq(_ends(), 1, "but it does not wait for ever")


func test_a_finale_that_fails_after_the_strike_began_is_the_end() -> void:
	_make_ready()
	GameClock.set_time(30, 20.0)
	escape.begin(ROUTE)
	GameClock.advance(3.0 * 60.0)
	quests.fail(FINALE)
	await wait_process_frames(2)
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"ash"])


func test_the_board_knows_when_it_is_too_late() -> void:
	_raise(&"known")
	GameClock.set_time(30, 17.0)
	assert_false(escape.is_too_late(ROUTE), "nobody has told the player")
	escape.learn_cauterize()
	assert_true(escape.is_too_late(ROUTE))
	GameClock.set_time(20, 17.0)
	assert_false(escape.is_too_late(ROUTE))
	_make_ready()
	GameClock.set_time(30, 20.5)
	assert_eq(escape.hours_needed(ROUTE), 0.0)
	assert_false(escape.is_too_late(ROUTE), "it can still be begun")


func test_a_failed_escape_can_be_tried_again() -> void:
	_make_ready()
	escape.begin(ROUTE)
	quests.fail(FINALE)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY)
	quests.refresh()
	assert_ne(quests.stage_of(FINALE), &"s", "it waits for the board")
	assert_true(escape.begin(ROUTE))
	assert_eq(quests.stage_of(FINALE), &"s")


func test_survivors_and_the_load_reach_the_outcome() -> void:
	var meter: MeterComponent = MeterComponent.new()
	meter.id = MeterComponent.VIRAL_LOAD
	meter.maximum = 100.0
	StoryRule.player().add_child(meter)
	meter.value = 49.0
	escape.set_survivor(&"npc.samples.mae")
	escape.set_survivor(&"npc.samples.abel")
	escape.set_survivor(&"npc.samples.abel", false)
	var outcome: EscapeOutcome = EscapeOutcome.capture(&"ash", escape)
	assert_false(outcome.is_carrier)
	assert_eq(outcome.survivors, [&"npc.samples.mae"] as Array[StringName])
	meter.value = 50.0
	assert_true(EscapeOutcome.capture(&"ash", escape).is_carrier)


func test_everything_survives_a_save() -> void:
	_make_ready()
	escape.set_survivor(&"npc.samples.mae")
	escape.begin(ROUTE)
	var state: Dictionary = JSON.parse_string(JSON.stringify(escape.save_state()))
	state["known"].append("route.test.cut_from_the_game")
	escape.free()
	escape = add_child_autofree(EscapeSystem.new()) as EscapeSystem
	escape.load_state(state)
	clear_signal_watcher()
	watch_signals(Events.progress)
	escape.refresh()
	assert_signal_not_emitted(Events.progress, "route_changed")
	assert_eq(escape.state_of(ROUTE), EscapeSystem.UNDERWAY)
	assert_eq(escape.packed(ROUTE, RouteDef.find(ROUTE).need(&"tape")), 3)
	assert_eq(escape.survivors(), [&"npc.samples.mae"] as Array[StringName])


func test_story_rules() -> void:
	_raise(&"known")
	assert_true(StoryRules.is_met({"if": "route", "route": String(ROUTE), "state": "known"}))
	StoryRules.apply_all([{"do": "delay_cauterize", "action": "x", "days": 2.0}])
	assert_true(StoryRules.is_met({"if": "cauterize", "fate": "delayed", "known": false}))
	assert_true(StoryRules.is_met({"if": "cauterize", "min": 31.0, "max": 31.0}))
	assert_false(StoryRules.is_met({"if": "cauterize", "max": 10.0}))
	StoryRules.apply_all([{"do": "stop_cauterize"}])
	assert_false(StoryRules.is_met({"if": "cauterize", "max": 100.0}), "no days left to count")
