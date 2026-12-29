extends ScenarioTest
## Every night visit happens at a hideout, runs its course and leaves nothing behind, and every
## answer to every guest at the door ends the conversation and sends the guest away.

const FOLDER: String = "res://game/night_visits/"
const MAX_WAYS: int = 20

var _director: NightDirector = null


## A claimed hideout, as far as the director cares.
class Home:
	extends Node2D
	var doors: Array[Node2D] = []

	func night_home_id() -> StringName:
		return &"hideout.test"

	func night_entrances() -> Array[Node2D]:
		return doors


## At night in a house of the town block, with nothing else planned.
func _open() -> void:
	await open_sandbox("director/town")
	GameClock.running = false
	var location: MapLocation = get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation
	var player: PlayerController = sandbox.player as PlayerController
	player.place(location.cell_to_world(Vector2i(43, 28)), Layers.Level.STREET)
	HealthComponent.of(player).invulnerable = true
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	await bot.navigation_settled()
	_clear_infected()
	var home: Home = Home.new()
	home.position = player.global_position
	home.add_to_group(NightSiege.HOMES)
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		if (node as Node2D).global_position.distance_to(home.position) < Units.m(12.0):
			home.doors.append(node as Node2D)
	# The front door is the southernmost. Doors of other chunks have other origins.
	home.doors.sort_custom(
		func(a: Node2D, b: Node2D) -> bool: return a.global_position.y > b.global_position.y
	)
	home.doors.resize(1)
	sandbox.world.add_child(home)
	GameClock.set_time(1, 23.5)
	_director = NightDirector.current(get_tree())
	_director.begin_night()
	_director.plan.waves.clear()
	_director.plan.events.clear()


func _clear_infected() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()


func _visits(of_script: String) -> Array[NightEventDef]:
	var result: Array[NightEventDef] = []
	for each: ContentDef in Content.registry(&"night_events").all():
		if (each as NightEventDef).script_path == FOLDER + of_script + ".gd":
			result.append(each as NightEventDef)
	assert_gt(result.size(), 0, of_script)
	return result


func _run(def: NightEventDef) -> NightEvent:
	var event: NightEvent = _director.start_event(def)
	assert_not_null(event, "%s starts" % def.id)
	return event


func _until_over(event: NightEvent, within: float) -> void:
	var id: StringName = event.def.id
	assert_true(await bot.wait_until(func() -> bool: return event.is_over, within), "%s ends" % id)
	await bot.frames(3)
	assert_eq(_director.active_events.size(), 0, id)


func test_sounds_come_and_go() -> void:
	await _open()
	for def: NightEventDef in _visits("night_sounds"):
		await _until_over(_run(def), 90.0)
		var brings: int = (def.params.get("enemies", []) as Array).size()
		assert_eq(_director.is_waiting_to_spawn(), brings > 0, def.id)
		_director._queue.clear()


func test_a_quiet_night_holds_the_waves_back() -> void:
	await _open()
	var wave: Dictionary = {
		"minute": _director.minute() + 60.0, "units": {"night_spawn.husk": 1}, "done": false
	}
	_director.plan.waves.append(wave)
	var before: float = wave["minute"]
	var calm: NightEventDef = (
		Content.registry(&"night_events").get_def(&"night_event.dead_calm") as NightEventDef
	)
	_run(calm)
	assert_almost_eq(wave["minute"] as float, before + calm.param("hold_minutes"), 0.1)


func test_deliveries_stay_when_their_light_is_out() -> void:
	await _open()
	for def: NightEventDef in _visits("night_delivery"):
		var before: int = _pickups()
		var event: NightEvent = _run(def)
		var expected: int = before + (def.params["items"] as Dictionary).size()
		assert_eq(_pickups(), expected, def.id)
		await _until_over(event, 150.0)
		assert_eq(_pickups(), expected, def.id)
		_director._queue.clear()
		_clear_infected()


func _pickups() -> int:
	return sandbox.find_children("*", "ItemPickup", true, false).size()


func test_people_who_come_through_are_gone_afterwards() -> void:
	await _open()
	for def: NightEventDef in _visits("night_march"):
		var event: NightEvent = _run(def)
		assert_eq(_people(), (def.params["enemies"] as Array).size(), def.id)
		await _until_over(event, 180.0)
		assert_true(
			await bot.wait_until(func() -> bool: return _people() == 0, 90.0),
			"%s leaves nobody behind" % def.id
		)


func _people() -> int:
	return get_tree().get_nodes_in_group(HumanSystem.UNITS).size()


func test_the_old_tenant_knocks_and_drops_what_it_carries() -> void:
	await _open()
	for def: NightEventDef in _visits("night_tenant"):
		var event: NightEvent = _run(def)
		watch_signals(Events.ui)
		assert_true(
			await bot.wait_until(
				func() -> bool: return get_signal_emit_count(Events.ui, "subtitle_requested") > 0,
				90.0
			),
			"it finds the door"
		)
		var tenant: Infected = event.get(&"_tenant") as Infected
		var blow: DamageInfo = DamageInfo.new()
		blow.amount = 10000.0
		HealthComponent.of(tenant).apply_damage(blow)
		await bot.frames(3)
		assert_true(event.is_over)
		assert_eq(_pickups(), (def.params["items"] as Dictionary).size())


func test_the_radio_says_each_thing_once() -> void:
	await _open()
	var def: NightEventDef = _visits("night_radio")[0]
	for message: String in def.params["messages"]:
		var event: NightEvent = _run(def)
		await _until_over(event, 5.0)
		var flag: StringName = StringName("night_visits.heard." + message.get_slice(".", 2))
		assert_true(QuestLog.current(get_tree()).has_flag(flag), message)
		var radio: NpcRadio = NpcRadio.current(get_tree())
		assert_true(
			await bot.wait_until(func() -> bool: return not radio.is_busy(), 120.0), message
		)


func test_a_guest_walks_up_knocks_and_gives_up() -> void:
	await _open()
	var def: NightEventDef = _visits("night_guest")[0]
	var guest: NightGuest = _run(def) as NightGuest
	watch_signals(Events.ui)
	await _until_over(guest, 200.0)
	assert_signal_emit_count(Events.ui, "subtitle_requested", roundi(def.param("knocks")))
	assert_eq(_guests(), 0)


func test_every_answer_sends_the_guest_away() -> void:
	await _open()
	for def: NightEventDef in _visits("night_guest"):
		var talk: DialogueDef = (
			Content.registry(DialogueDef.KIND).get_def(StringName(def.params["dialogue"] as String))
			as DialogueDef
		)
		var ways: Array[int] = []
		for _way: int in MAX_WAYS:
			_fill_pockets()
			var guest: NightGuest = _run(def) as NightGuest
			var has_more: bool = _walk(talk, ways)
			assert_true(guest.has_answer, "%s is answered" % def.id)
			_director._queue.clear()
			_director._finish_events()
			if not has_more:
				break
		await bot.frames(3)
		assert_eq(_guests(), 0, "%s leaves nobody behind" % def.id)


func test_the_player_can_answer_through_the_door() -> void:
	await _open()
	var guest: NightGuest = _run(_visits("night_guest")[0]) as NightGuest
	assert_true(await bot.wait_until(func() -> bool: return guest._knocks > 0, 90.0))
	assert_true(await bot.use(guest._spot, 20.0), "the bot walks to the door and speaks")
	assert_true(DialogueStage.current(get_tree()).is_open())


func _guests() -> int:
	return sandbox.find_children("*", "Npc", true, false).size()


func _fill_pockets() -> void:
	var bag: InventoryComponent = InventoryComponent.of(sandbox.player)
	for id: StringName in [&"item.suppressant", &"item.bandage", &"item.canned_food"]:
		if bag.count_of(id) < 2:
			bag.give(ItemStack.create(id, 2))


## Goes one way through a conversation and counts `ways` up to the next. False after the last.
func _walk(talk: DialogueDef, ways: Array[int]) -> bool:
	var runner: DialogueRunner = DialogueRunner.new()
	runner.begin(talk)
	var depth: int = 0
	var widths: Array[int] = []
	for _step: int in 50:
		if runner.is_over:
			break
		if runner.choices.is_empty():
			runner.advance()
			continue
		if ways.size() <= depth:
			ways.append(0)
		widths.append(runner.choices.size())
		runner.choose(ways[depth])
		depth += 1
	assert_true(runner.is_over, "%s ends after %s" % [talk.id, ways])
	while not ways.is_empty():
		ways[-1] += 1
		if ways[-1] < widths[ways.size() - 1]:
			return true
		ways.pop_back()
	return false
