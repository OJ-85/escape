extends ScenarioTest
## The false knock: a voice at the door of the hideout, how to find out whose it is, and what
## happens to whoever opens without looking.

const EVENT: StringName = &"night_event.caller_knock"


## A claimed hideout, as far as the director cares.
class Home:
	extends Node2D
	var doors: Array[Node2D] = []

	func night_home_id() -> StringName:
		return &"hideout.test"

	func night_entrances() -> Array[Node2D]:
		return doors


func after_each() -> void:
	(Content.registry(&"night_events").get_def(EVENT) as NightEventDef).params["caller_share"] = 0.6
	super()


## At night in a house of the town block, with somebody at the door.
func _open(is_caller: bool) -> CallerKnock:
	await open_sandbox("director/town")
	GameClock.running = false
	var location: MapLocation = get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation
	var player: PlayerController = sandbox.player as PlayerController
	player.place(location.cell_to_world(Vector2i(43, 28)), Layers.Level.STREET)
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	await bot.navigation_settled()
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	var home: Home = Home.new()
	home.position = player.global_position
	home.add_to_group(NightSiege.HOMES)
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		if (node as Node2D).global_position.distance_to(home.position) < Units.m(12.0):
			home.doors.append(node as Node2D)
	home.doors.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.y > b.position.y)
	home.doors.resize(1)
	sandbox.world.add_child(home)
	GameClock.set_time(1, 23.5)
	var director: NightDirector = NightDirector.current(get_tree())
	director.begin_night()
	director.plan.waves.clear()
	var def: NightEventDef = Content.registry(&"night_events").get_def(EVENT) as NightEventDef
	def.params["caller_share"] = 1.0 if is_caller else 0.0
	watch_signals(Events.ui)
	return director.start_event(def) as CallerKnock


func _lines() -> Array[StringName]:
	var result: Array[StringName] = []
	for index: int in get_signal_emit_count(Events.ui, "subtitle_requested"):
		result.append(get_signal_parameters(Events.ui, "subtitle_requested", index)[1])
	return result


func _knocks_heard(event: CallerKnock) -> int:
	return event.get(&"_knocks") as int


func _listen(event: CallerKnock) -> StringName:
	var listen: CallerListen = event.get(&"_listen") as CallerListen
	(sandbox.player as PlayerController).place(listen.global_position, Layers.Level.STREET)
	assert_true(await bot.use(listen, 5.0), "the player can listen at the door")
	return get_signal_parameters(Events.ui, "toast_requested")[0]


func test_a_caller_knocks_and_repeats_itself() -> void:
	var event: CallerKnock = await _open(true)
	assert_not_null(event)
	assert_true(
		await bot.wait_until(func() -> bool: return _knocks_heard(event) >= 3, 60.0),
		"it walks up to the door and knocks"
	)
	assert_lt(event.caller.global_position.distance_to(event.door.global_position), Units.m(2.5))
	var line: StringName = (event.caller.behaviour as CallerBehaviour).line
	assert_eq(_lines(), [line, line, line] as Array[StringName])
	assert_eq(await _listen(event), &"caller.listen.caller")


func test_opening_to_a_caller_is_a_mistake() -> void:
	var event: CallerKnock = await _open(true)
	await bot.wait_until(func() -> bool: return _knocks_heard(event) >= 1, 60.0)
	var player: PlayerController = sandbox.player as PlayerController
	var inwards: Vector2 = event.caller.global_position.direction_to(event.door.global_position)
	player.place(event.door.global_position + inwards * Units.m(0.9), Layers.Level.STREET)
	await seconds(0.5)
	assert_eq(HealthComponent.of(player).health, 100.0, "the door keeps it out")
	assert_true(event.door.open())
	assert_true(
		await bot.wait_until(func() -> bool: return HealthComponent.of(player).health < 100.0, 4.0),
		"it was waiting for that"
	)
	assert_true(event.is_over)


func test_it_goes_away_from_a_door_that_stays_shut() -> void:
	var event: CallerKnock = await _open(true)
	var door: Vector2 = event.door.global_position
	assert_true(await bot.wait_until(func() -> bool: return event.is_over, 110.0))
	assert_false(event.door.is_broken)
	var is_far: Callable = func() -> bool:
		return event.caller.global_position.distance_to(door) > Units.m(8.0)
	assert_true(await bot.wait_until(is_far, 20.0))


func test_a_survivor_says_something_new_and_pays_for_the_help() -> void:
	var event: CallerKnock = await _open(false)
	await bot.wait_until(func() -> bool: return _knocks_heard(event) >= 3, 40.0)
	assert_eq(
		_lines(),
		[&"caller.survivor_1", &"caller.survivor_2", &"caller.survivor_3"] as Array[StringName]
	)
	assert_eq(await _listen(event), &"caller.listen.survivor")
	assert_true(event.door.open())
	await seconds(0.3)
	assert_eq(sandbox.find_children("*", "ItemPickup", true, false).size(), 1)
	assert_true(event.is_over)
