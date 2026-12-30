extends RegionStoryTest
## Every hideout of the five regions, with all of its doors shut: the night still gets there.

const REGIONS: Array[StringName] = [
	&"region.millrace", &"region.brennock", &"region.stacks", &"region.coldwater", &"region.buffer"
]
const SEARCHES: int = 40
const LEAST_FOUND: int = 38
## A breach on day 10 or later has to reach somebody who does nothing about it.
const REACH_SECONDS: float = 90.0


func _homes() -> Array[MapLocation]:
	var result: Array[MapLocation] = []
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if not (node as MapLocation).markers(HideoutArea.TYPE).is_empty():
			result.append(node as MapLocation)
	return result


## Puts the player beside the bed, claims the place and shuts every door in it.
func _move_in(location: MapLocation) -> Hideout:
	var at: Vector2 = location.markers(&"rest")[0].global_position() + Vector2(0, Units.m(1.0))
	WorldStreamer.current(get_tree()).load_now(at)
	_bot.player.call(&"place", at, Layers.Level.STREET)
	await _bot.frames(30)
	var home: Hideout = null
	for node: Node in get_tree().root.find_children("*", "Hideout", true, false):
		if (node as Hideout).area.location == location:
			home = node as Hideout
	home.state.claim(home.area)
	for node: Node in get_tree().root.find_children("*", "MapDoor", true, false):
		var door: MapDoor = node as MapDoor
		if door.is_open and NightSiege.is_part_of(home, door.global_position):
			door.close()
	await _bot.frames(10)
	return home


func test_shut_doors_do_not_keep_the_night_away() -> void:
	var seen: int = 0
	for region: StringName in REGIONS:
		await _open(region)
		GameClock.set_time(10, 23.1)
		GameClock.running = false
		for location: MapLocation in _homes():
			var home: Hideout = await _move_in(location)
			var finder: NightEntry = NightEntry.new(_bot.player)
			var random: RandomNumberGenerator = RandomNumberGenerator.new()
			random.seed = 5
			var found: int = 0
			for _search: int in SEARCHES:
				if finder.find(_bot.player.global_position, random) != NightEntry.NOWHERE:
					found += 1
			assert_gte(found, LEAST_FOUND, "ways to %s" % home.area.id)
			seen += 1
		GameFlow.change_to(GameFlow.State.LOADING)
		GameFlow.change_to(GameFlow.State.MENU)
	assert_eq(seen, 10, "hideouts")


func test_a_shut_inner_door_does_not_hold_till_dawn() -> void:
	await _open(&"region.coldwater")
	GameClock.set_time(10, 23.1)
	GameClock.running = false
	var home: Hideout = null
	for location: MapLocation in _homes():
		if location.location_id == &"location.coldwater.orchard_farm":
			home = await _move_in(location)
	assert_not_null(home)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	var director: NightDirector = NightDirector.current(get_tree())
	director.begin_night(NightPlan.new())
	var entrance: MapDoor = NightSiege.entrances_of(home)[0] as MapDoor
	entrance.break_down()
	var step: Vector2 = home.global_position.direction_to(entrance.global_position)
	for index: int in 3:
		var side: Vector2 = step.orthogonal() * Units.m(index - 1.0)
		director.spawn(
			&"enemy.husk",
			entrance.global_position + step * Units.m(3.0) + side,
			Layers.Level.STREET
		)
	var is_reached: Callable = func() -> bool:
		for infected: Infected in director.living():
			if infected.perception.sees_target and infected.state == Infected.State.ATTACK:
				return true
		return false
	assert_true(await _bot.wait_until(is_reached, REACH_SECONDS), "they get to the player")


## Shut in on day 4 with nothing on the windows.
func _shut_in(day: int, boarded: bool) -> Array[int]:
	await _open(&"region.millrace")
	GameClock.set_time(day, 23.1)
	GameClock.running = false
	var home: Hideout = await _move_in(_homes()[0])
	(HealthComponent.of(_bot.player) as HealthComponent).invulnerable = true
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	for place: HideoutBarricade in HideoutSystem.current(get_tree()).barricades(home.area.id):
		if boarded or place.host is MapDoor:
			place.load_state({"built": true, "health": 100000.0})
	# How many windows were broken, and how many came in.
	var count: Array[int] = [0, 0]
	var smashed: Callable = func(_window: Node) -> void: count[0] += 1
	(Events.domain(&"world_map") as WorldMapEvents).window_smashed.connect(smashed)
	var director: NightDirector = NightDirector.current(get_tree())
	director.begin_night(NightPlan.new())
	var side: float = home.night_home_rect().size.y / 2.0 + Units.m(4.0)
	# Who climbs follows from its name, which chance gives, so about one time in thirty none of
	# eight would. More come until one does.
	var has_climber: bool = false
	var sent: int = 0
	while sent < 8 or not has_climber:
		var infected: Infected = director.spawn(
			&"enemy.husk",
			home.global_position + Vector2(Units.m(sent % 8 - 4.0), side),
			Layers.Level.STREET
		)
		has_climber = has_climber or NightIntruder.is_one(infected)
		sent += 1
	var is_in: Callable = func() -> bool:
		count[1] = 0
		for infected: Infected in director.living():
			count[1] += int(home.night_home_rect().has_point(infected.global_position))
		return count[1] > 0
	await _bot.wait_until(is_in, 45.0)
	(Events.domain(&"world_map") as WorldMapEvents).window_smashed.disconnect(smashed)
	GameFlow.change_to(GameFlow.State.LOADING)
	GameFlow.change_to(GameFlow.State.MENU)
	return count


func test_bare_windows_let_them_in_from_day_four() -> void:
	var early: Array[int] = await _shut_in(3, false)
	assert_eq(early, [0, 0] as Array[int], "not before that")
	var late: Array[int] = await _shut_in(4, false)
	assert_gt(late[0], 0, "glass breaks")
	assert_gt(late[1], 0, "somebody climbs in")


func test_a_blow_throws_a_climber_back_out() -> void:
	await _open(&"region.millrace")
	GameClock.set_time(2, 12.0)
	var home: Hideout = await _move_in(_homes()[0])
	var window: MapWindow = home.night_windows()[0]
	var room: Rect2 = home.night_home_rect()
	var out: Vector2 = window.global_position.direction_to(room.get_center()) * -Units.m(2.0)
	var husk: Infected = InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", window.global_position + out, Layers.Level.STREET
	)
	await _bot.frames(5)
	NightIntruder.send(husk, window, room)
	var climbs: Callable = func() -> bool:
		var order: NightIntruder = NightIntruder.of(husk)
		return order != null and order.step == NightIntruder.Step.CLIMB
	assert_true(await _bot.wait_until(climbs, 15.0))
	assert_true(window.is_smashed)
	await _bot.frames(60)
	HealthComponent.of(husk).apply_damage(DamageInfo.create(2.0, DamageInfo.BLUNT))
	await _bot.frames(5)
	assert_null(NightIntruder.of(husk))
	assert_false(husk.has_hands_full)
	assert_false(room.has_point(husk.global_position), "back in the street")
	GameFlow.change_to(GameFlow.State.LOADING)
	GameFlow.change_to(GameFlow.State.MENU)


func test_boards_keep_climbers_out() -> void:
	assert_eq(await _shut_in(4, true), [0, 0] as Array[int])


## Someone who waits on a roof is hunted: by a climbing Sprinter first, by a Nightjar later.
func test_a_roof_is_no_shelter() -> void:
	Content.tuning(&"director").override("roof.hunter_after_s", 5.0)
	for day: int in [3, 7]:
		await _open(&"region.millrace")
		var player: PlayerController = _bot.player as PlayerController
		var top: MapMarker = null
		for location: MapLocation in _homes():
			for marker: MapMarker in location.markers(&"link"):
				if marker.level == Layers.Level.ROOF and marker.text("kind") != "zipline":
					top = marker
		WorldStreamer.current(get_tree()).load_now(top.global_position())
		player.place(top.global_position(), Layers.Level.ROOF)
		GameClock.set_time(day, 23.1)
		GameClock.running = false
		var director: NightDirector = NightDirector.current(get_tree())
		director.begin_night(NightPlan.new())
		var hits: Array[StringName] = []
		var note: Callable = func(attacker: Node, _kind: StringName) -> void:
			var infected: Infected = attacker as Infected
			if infected != null and infected.perception.target == player:
				if LevelBody.level_of(infected) == Layers.Level.ROOF:
					hits.append(infected.def.id)
		Events.combat.attack_started.connect(note)
		await _bot.wait_until(func() -> bool: return not hits.is_empty(), 60.0)
		Events.combat.attack_started.disconnect(note)
		assert_has(hits, director.roof_watch.hunter_on(day), "on day %d" % day)
		GameFlow.change_to(GameFlow.State.LOADING)
		GameFlow.change_to(GameFlow.State.MENU)
	Content.tuning(&"director").clear_overrides()
