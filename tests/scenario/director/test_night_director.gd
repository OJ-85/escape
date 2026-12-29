extends ScenarioTest
## The director at work on the streets of the town block.

const NIGHTS: int = 100
const CENTRE: Vector2 = Vector2(0, -368)

var _sent: Array[Dictionary] = []


## A claimed hideout, as far as the director cares.
class Home:
	extends Node2D
	var doors: Array[Node2D] = []

	func night_home_id() -> StringName:
		return &"hideout.test"

	func night_entrances() -> Array[Node2D]:
		return doors


func after_each() -> void:
	NightDirector.events().infected_sent.disconnect(_on_sent)
	_sent.clear()
	Content.tuning(&"director").clear_overrides()
	super()


func _open() -> NightDirector:
	NightDirector.events().infected_sent.connect(_on_sent)
	await open_sandbox("director/town")
	GameClock.running = false
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	WorldStreamer.current(get_tree()).load_now(sandbox.player.global_position)
	await bot.navigation_settled()
	HealthComponent.of(sandbox.player).invulnerable = true
	return NightDirector.current(get_tree())


func _on_sent(infected: Infected) -> void:
	var at: Vector2 = infected.global_position
	# What events bring is not part of the waves that are counted here.
	if infected.def.has_tag(NightDirector.OWN_ORDERS):
		return
	_sent.append({"at": at, "from_player": at.distance_to(sandbox.player.global_position)})


func test_waves_come_out_of_sight_and_reach_the_player() -> void:
	var director: NightDirector = await _open()
	GameClock.advance_to_hour(23.1)
	assert_not_null(director.plan, "nightfall makes a plan")
	GameClock.advance(30.0)
	await seconds(8.0)
	assert_gt(_sent.size(), 0, "the first wave came")
	var nearest: float = Content.tuning(&"director").number("spawn.minimum_m")
	for unit: Dictionary in _sent:
		assert_gte(Units.to_metres(unit["from_player"] as float), nearest)
	assert_true(
		await bot.wait_until(func() -> bool: return _nearest(director) < Units.m(9.0), 40.0),
		"they come looking"
	)
	GameClock.advance_to_hour(6.0)
	assert_null(director.plan, "dawn ends it")
	(sandbox.player as PlayerController).place(Vector2(-1500, -368), Layers.Level.STREET)
	await seconds(3.0)
	assert_eq(director.living().size(), 0, "and they are gone by day")


func _nearest(director: NightDirector) -> float:
	var best: float = INF
	for infected: Infected in director.living():
		var at: Vector2 = infected.global_position
		best = minf(best, at.distance_to(sandbox.player.global_position))
	return best


## Puts the player into the first building south of the street and claims it.
func _move_into_a_house() -> Home:
	var location: MapLocation = get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation
	(sandbox.player as PlayerController).place(
		location.cell_to_world(Vector2i(43, 28)), Layers.Level.STREET
	)
	WorldStreamer.current(get_tree()).load_now(sandbox.player.global_position)
	await bot.navigation_settled()
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	var home: Home = Home.new()
	home.position = sandbox.player.global_position
	home.add_to_group(NightSiege.HOMES)
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		if (node as Node2D).global_position.distance_to(home.position) < Units.m(12.0):
			home.doors.append(node as Node2D)
	sandbox.world.add_child(home)
	home.doors.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.y > b.position.y)
	return home


func test_a_siege_breaks_the_weakest_door() -> void:
	var director: NightDirector = await _open()
	GameClock.set_time(1, 23.5)
	watch_signals(Events.hideout)
	var home: Home = await _move_into_a_house()
	assert_gt(home.doors.size(), 1, "it has several doors")
	var weakest: MapDoor = home.doors[0] as MapDoor
	HealthComponent.of(weakest).health = 30.0
	assert_eq(NightSiege.entrances_of(home)[0], weakest as Node2D)
	director.begin_night()
	assert_true(director.send([&"enemy.husk", &"enemy.husk", &"enemy.husk"]), "a way in exists")
	assert_true(
		await bot.wait_until(func() -> bool: return weakest.is_broken, 120.0),
		"they break the weakest door"
	)
	assert_signal_emitted_with_parameters(Events.hideout, "siege_started", [&"hideout.test"])
	director.end_night()
	assert_signal_emitted_with_parameters(Events.hideout, "siege_ended", [&"hideout.test"])


func test_a_power_cut_darkens_the_lamps_and_gives_them_back() -> void:
	var director: NightDirector = await _open()
	watch_signals(NightDirector.events())
	director.begin_night()
	var lit: int = _lit_lamps()
	assert_gt(lit, 0)
	var def: NightEventDef = (
		Content.registry(&"night_events").get_def(&"night_event.power_cut") as NightEventDef
	)
	assert_not_null(director.start_event(def))
	assert_signal_emitted(NightDirector.events(), "power_cut")
	await seconds(def.param("flicker_seconds") + 1.0)
	assert_eq(_lit_lamps(), 0)
	await seconds(def.param("seconds"))
	assert_eq(_lit_lamps(), lit)
	assert_signal_emitted(NightDirector.events(), "event_ended")


func _lit_lamps() -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group(Groups.LIGHT_SOURCE):
		count += int(node.get_parent() is MapLight and (node as PointLight2D).enabled)
	return count


func test_a_drift_comes_out_of_the_dark() -> void:
	var director: NightDirector = await _open()
	GameClock.set_time(1, 23.5)
	InfectedSystem.current(get_tree()).target_rules.append(
		func(_infected: Infected, _target: Node2D) -> bool: return false
	)
	director.begin_night()
	director.plan.waves.clear()
	var def: NightEventDef = (
		Content.registry(&"night_events").get_def(&"night_event.drift_passes") as NightEventDef
	)
	assert_not_null(director.start_event(def))
	await seconds(6.0)
	assert_eq(director.active_events.size(), 0, "everybody is there")
	assert_eq(director.living().size(), 21)
	var horde: DriftHorde = DriftHorde.of(director.living()[0])
	assert_eq(horde.members.size(), 21, "in one horde")
	assert_eq(director.attackers().size(), 0, "which takes no orders")
	assert_true(
		await bot.wait_until(func() -> bool: return _nearest(director) < Units.m(12.0), 60.0),
		"it passes close by"
	)


func _start(director: NightDirector, event: String) -> NightEvent:
	var id: StringName = StringName("night_event." + event)
	return director.start_event(Content.registry(&"night_events").get_def(id) as NightEventDef)


func test_events_that_need_a_home_wait_for_one() -> void:
	var director: NightDirector = await _open()
	GameClock.set_time(1, 23.5)
	director.begin_night()
	assert_null(_start(director, "knock"))
	await _move_into_a_house()
	director.plan.waves.clear()
	assert_not_null(_start(director, "heavy_at_the_door"))
	await seconds(3.0)
	assert_eq(director.living().size(), 3)
	assert_eq(director.living()[0].def_id, &"enemy.sprinter")


func test_who_knocks_decides_what_an_open_door_brings() -> void:
	var director: NightDirector = await _open()
	GameClock.set_time(1, 23.5)
	await _move_into_a_house()
	watch_signals(Events.ui)
	for is_survivor: bool in [true, false]:
		director.begin_night()
		director.plan.waves.clear()
		var knock: NightEvent = _start(director, "knock")
		knock.set(&"is_survivor", is_survivor)
		await seconds(1.0)
		var line: StringName = &"director.knock.survivor_1"
		if not is_survivor:
			line = &"director.knock.other"
		assert_signal_emitted_with_parameters(
			Events.ui, "subtitle_requested", [&"director.knock.speaker", line, 4.0]
		)
		var gifts: int = sandbox.find_children("*", "ItemPickup", true, false).size()
		var door: MapDoor = knock.get(&"door") as MapDoor
		assert_true(door.open())
		await seconds(3.0)
		assert_eq(director.living().size(), 0 if is_survivor else 3)
		var gifts_now: int = sandbox.find_children("*", "ItemPickup", true, false).size()
		assert_eq(gifts_now - gifts, 1 if is_survivor else 0)
		assert_eq(director.active_events.size(), 0)
		door.close()


func test_hunters_land_on_a_roof() -> void:
	var director: NightDirector = await _open()
	GameClock.set_time(1, 23.5)
	director.begin_night()
	director.plan.waves.clear()
	assert_not_null(_start(director, "roof_hunters"))
	assert_eq(director.living().size(), 2)
	for hunter: Infected in director.living():
		assert_eq(LevelBody.level_of(hunter), Layers.Level.ROOF)
	assert_true(
		await bot.wait_until(func() -> bool: return _nearest(director) < Units.m(3.0), 30.0),
		"they come down to the player"
	)


func test_a_night_survives_saving() -> void:
	var director: NightDirector = await _open()
	Events.hideout.heat_changed.emit(&"hideout.test", 40.0)
	GameClock.advance_to_hour(23.1)
	GameClock.advance(30.0)
	await seconds(5.0)
	var living: int = director.living().size()
	assert_gt(living, 0)
	var state: Dictionary = JSON.parse_string(JSON.stringify(director.save_state())) as Dictionary
	var planned: Dictionary = director.plan.to_dict()
	director.load_state(state)
	assert_eq(director.living().size(), living, "it knows its own again")
	assert_eq(JSON.stringify(director.plan.to_dict()), JSON.stringify(planned))
	assert_eq(director.conditions().heat, 40.0)


## Nights 1 to 40, two and a half times over, with the clock running fast.
func test_a_hundred_nights_send_what_was_planned() -> void:
	var director: NightDirector = await _open()
	Content.tuning(&"director").override("spawn.gap_seconds", 0.0)
	var bands: Dictionary = Content.tuning(&"director").table("bands")
	var planned: int = 0
	for night: int in NIGHTS:
		GameClock.set_time(night % 40 + 1, 22.9)
		Events.hideout.heat_changed.emit(&"hideout.test", night * 37.0 / 40.0)
		GameClock.advance(10.0)
		var plan: NightPlan = director.plan
		# Events bring their own, which would blur the count.
		plan.events.clear()
		planned += plan.units()
		if bands.has(str(night % 40 + 1)):
			var band: Array = bands[str(night % 40 + 1)]["units"]
			assert_between(float(plan.units()), band[0] as float, band[1] as float)
		var before: int = _sent.size()
		while GameClock.is_night():
			GameClock.advance(35.0)
			await wait_physics_frames(2)
			while director.is_waiting_to_spawn():
				await wait_physics_frames(1)
				_remove(director)
		if _sent.size() - before < plan.units():
			gut.p("Night %d sent %d of %d" % [night, _sent.size() - before, plan.units()])
	gut.p("Planned %d units, sent %d" % [planned, _sent.size()])
	assert_gt(float(_sent.size()), planned * 0.95, "almost everything planned found a way in")
	assert_true(_sent.size() <= planned)


func _remove(director: NightDirector) -> void:
	for infected: Infected in director.living():
		infected.remove_from_group(Groups.INFECTED)
		infected.queue_free()
