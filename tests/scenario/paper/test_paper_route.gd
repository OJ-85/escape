extends RegionStoryTest
## A bot goes the whole Paper route in the real regions: from choosing it at the board, over
## Sayre in Brennock and the errands in the Buffer, to the bus behind Checkpoint 9.

const ROUTE: StringName = &"route.paper"
const RIGHT: Array[String] = ["paper.mott.name_2", "paper.mott.firm_1", "paper.mott.day_3"]


func _state(quest: String) -> StringName:
	return _quests.state_of(StringName("quest.paper." + quest))


func _bag() -> InventoryComponent:
	return InventoryComponent.of(_bot.player)


func _give(item: StringName, count: int) -> void:
	_bag().give(ItemStack.create(item, count))


func _choose() -> void:
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	_quests.set_flag(&"main.paper_lead")
	escape.refresh()
	assert_true(escape.choose(ROUTE), "the route is on the board")
	_quests.refresh()
	await _bot.seconds(0.6)
	assert_eq(_state("price"), QuestLog.ACTIVE)


func _pay_sayre() -> void:
	await _talk(&"npc.main.sayre", ["paper.price_ask.topic", "paper.price_ask.yes"])
	assert_eq(_quests.stage_of(&"quest.paper.price"), &"pay")
	_give(&"item.tape", 2)
	_give(&"item.electronics", 2)
	await _talk(&"npc.main.sayre", ["paper.price_pay.topic"])
	assert_eq(_state("price"), QuestLog.COMPLETED)
	assert_eq(_bag().count_of(&"item.paper_blank"), 1)
	assert_eq(_bag().count_of(&"item.tape") + _bag().count_of(&"item.electronics"), 0)


func _travel_to_the_buffer() -> void:
	for step: Array in [
		[&"crossing.brennock_stacks", &"region.stacks"],
		[&"crossing.stacks_coldwater", &"region.coldwater"],
		[&"crossing.coldwater_buffer", &"region.buffer"],
	]:
		if not is_failing():
			RegionService.current().open_crossing(step[0] as StringName)
			await _cross(step[0] as StringName, step[1] as StringName)


func _checkpoint() -> MapLocation:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == &"location.buffer.checkpoint_9":
			return node as MapLocation
	return null


func _cell(x: int, y: int) -> Vector2:
	return _checkpoint().cell_to_world(Vector2i(x, y))


## Walks from the road into the office, past the guard who sits in it.
func _stamp() -> void:
	PaperDisguise.dress(_bag())
	await _put(_marker(&"marker", "id", &"buffer.checkpoint.gate"))
	_bot.player.call(&"place", _cell(20, 44), Layers.Level.STREET)
	await _bot.seconds(0.5)
	assert_true(await _bot.go_to(_cell(16, 56), 20.0, 30.0), "in the office")
	for node: Node in get_tree().get_nodes_in_group(StoryPlace.GROUP):
		var place: StoryPlace = node as StoryPlace
		if place.place_id == &"buffer.checkpoint.office":
			assert_true(await _bot.use(place, 12.0), "used the stamp")
	await _bot.seconds(0.4)
	var disguise: PaperDisguise = PaperDisguise.current(get_tree())
	assert_false(disguise.is_blown(), "nobody minded")
	assert_eq(_state("stamp"), QuestLog.COMPLETED)
	assert_eq(_bag().count_of(&"item.paper_stamped"), 1)
	_bag().equipment.remove(PaperDisguise.UNIFORM, 1)
	_give(PaperDisguise.UNIFORM, 1)


func _walk_out() -> void:
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	escape.pack(ROUTE)
	assert_eq(escape.state_of(ROUTE), EscapeSystem.READY)
	assert_true(escape.begin(ROUTE))
	GameClock.set_time(GameClock.day() + 1, 11.0)
	await _put(_marker(&"marker", "id", &"buffer.checkpoint.gate"))
	_bot.player.call(&"place", _cell(8, 44), Layers.Level.STREET)
	await _bot.seconds(0.8)
	PaperDisguise.dress(_bag())
	await _bot.seconds(0.8)
	var shift: PaperCheckpoint = PaperCheckpoint.current(get_tree())
	assert_eq(shift.stage(), &"gate")
	if is_failing():
		return
	assert_true(await _bot.use(shift.cast[PaperCheckpoint.MOTT], 25.0), "at the barrier")
	await _say(RIGHT)
	assert_true(await _bot.go_to(_cell(22, 33), 16.0, 25.0), "at the gap")
	for _step: int in 240:
		if shift.stage() != &"line":
			break
		if _bot.player.global_position.distance_to(shift.own_place()) > 20.0:
			await _bot.go_to(shift.own_place(), 8.0, 10.0)
		_bot.aim_at(_bot.player.global_position + Vector2(0, -400))
		await _bot.seconds(0.5)
	_bot.stop_aiming()
	assert_eq(shift.stage(), &"blood")
	if is_failing():
		return
	assert_true(await _bot.use(shift.cast[PaperCheckpoint.ILVES], 25.0), "in the tent")
	await _say(["paper.ilves.swap"])
	assert_eq(shift.stage(), &"out")
	assert_true(await _bot.go_to(_cell(22, 33), 16.0, 30.0))
	await _bot.go_to(_cell(34, 40), 32.0, 30.0)


func test_a_bot_goes_the_whole_route() -> void:
	watch_signals(Events.progress)
	await _open(&"region.brennock")
	await _choose()
	await _pay_sayre()
	await _travel_to_the_buffer()
	if is_failing():
		return
	assert_eq(_state("uniform"), QuestLog.ACTIVE, "the errands wait here")
	await _use(&"buffer.motor_pool.uniform")
	HeistSystem.current(get_tree()).finish(HeistSystem.WON)
	await _bot.seconds(0.4)
	assert_eq(_bag().count_of(PaperDisguise.UNIFORM), 1)
	await _stamp()
	await _talk(&"npc.buffer.amsel", ["paper.name_ask.topic", "paper.name_ask.yes"])
	assert_eq(_bag().count_of(&"item.paper_orders"), 1)
	assert_eq(_bag().count_of(&"item.paper_stamped"), 0)
	Debug.execute("viral 24")
	_give(&"item.suppressant", 1)
	await _talk(&"npc.buffer.okafor", ["paper.blood_ask.topic", "paper.blood_ask.pay"])
	assert_eq(_state("blood"), QuestLog.COMPLETED)
	assert_eq(_bag().count_of(PaperBlood.SAMPLE), 1)
	if is_failing():
		return
	await _walk_out()
	await get_tree().create_timer(0.5).timeout
	assert_signal_emitted_with_parameters(Events.progress, "ending_reached", [&"paper"])


func test_the_favours_that_not_everybody_needs() -> void:
	await _open(&"region.brennock")
	await _choose()
	for step: StringName in [&"paper.agreed", &"paper.paid"]:
		_quests.set_flag(step)
		await _bot.seconds(0.6)
	assert_eq(_state("price"), QuestLog.COMPLETED)
	Debug.execute("companion companions.teo here")
	_give(&"item.tape", 3)
	await _talk(&"npc.main.sayre", ["paper.crew.topic", "paper.crew.yes"])
	assert_true(_quests.has_flag(PaperCheckpoint.CREW), "a longer sheet")
	assert_eq(_bag().count_of(&"item.tape"), 0)
	await _travel_to_the_buffer()
	await _use(&"buffer.motor_pool.uniform")
	HeistSystem.current(get_tree()).finish(HeistSystem.WON)
	await _bot.seconds(0.4)
	await _talk(&"npc.buffer.okafor", ["paper.blood_ask.topic", "paper.blood_ask.own"])
	assert_eq(_bag().count_of(PaperBlood.SAMPLE), 1, "clean blood of their own")
	PaperDisguise.undress(_bag())
	_give(&"item.cloth", 2)
	await _talk(&"npc.buffer.doyle", ["paper.spare.topic", "paper.spare.yes"])
	assert_eq(_bag().count_of(PaperDisguise.UNIFORM), 1, "a second uniform")
