extends ScenarioTest
## The player slips through the back door of the corner shop and shuts it, with infected behind.

const STREET: Layers.Level = Layers.Level.STREET
const INSIDE: Vector2i = Vector2i(7, 10)
const OUTSIDE: Vector2i = Vector2i(7, 13)

var _door: MapDoor = null


func after_each() -> void:
	GameClock.reset()
	super()


func _place() -> MapLocation:
	return get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation


## Opens the shop at night with hunters outside the door and the player just gone inside.
func _chase(enemy: StringName, count: int = 1, aside: float = 0.0) -> Array[Infected]:
	await open_sandbox("world/corner_shop")
	GameClock.set_time(1, 23.0)
	GameClock.running = false
	var inside: Vector2 = _place().cell_to_world(INSIDE)
	var outside: Vector2 = _place().cell_to_world(OUTSIDE)
	WorldStreamer.current(get_tree()).load_now(inside)
	await bot.navigation_settled()
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		node.queue_free()
	HealthComponent.of(sandbox.player).invulnerable = true
	(sandbox.player as PlayerController).place(outside, STREET)
	var nearest: float = INF
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		var distance: float = (node as Node2D).global_position.distance_to(inside)
		if distance < nearest:
			nearest = distance
			_door = node as MapDoor
	var hunters: Array[Infected] = []
	for index: int in count:
		var at: Vector2 = outside + Vector2(aside + (index - (count - 1) / 2.0) * 30.0, 70.0)
		hunters.append(InfectedSystem.current(get_tree()).spawn(enemy, at, STREET))
	await wait_physics_frames(3)
	for hunter: Infected in hunters:
		hunter.perception.alert_to(sandbox.player)
		hunter.set_state(Infected.State.CHASE)
	await seconds(0.3)
	(sandbox.player as PlayerController).place(inside, STREET)
	return hunters


func _is_broken() -> bool:
	return _door.is_broken


## Seconds until the door falls, or the limit.
func _hold(limit: float, noisy: bool) -> float:
	var frames: int = 0
	while not _door.is_broken and frames < limit * 60.0:
		if noisy and frames % 300 == 0:
			var noise: NoiseEvent = NoiseEvent.new()
			noise.position = sandbox.player.global_position
			noise.radius_m = 12.0
			noise.team = Groups.PLAYER
			noise.source = sandbox.player
			Events.senses.noise_emitted.emit(noise)
		await get_tree().physics_frame
		frames += 1
	gut.p("Door: %.0f s, health %.0f" % [frames / 60.0, HealthComponent.of(_door).health])
	return frames / 60.0


func test_a_husk_that_hears_its_prey_gets_through() -> void:
	var husks: Array[Infected] = await _chase(&"enemy.husk")
	var held: float = await _hold(90.0, true)
	assert_true(_door.is_broken, "the door falls")
	assert_gt(held, 20.0, "but it buys time")
	var is_near: Callable = func() -> bool:
		return husks[0].global_position.distance_to(sandbox.player.global_position) < Units.m(1.6)
	assert_true(await bot.wait_until(is_near, 10.0), "and it comes for the player")


func test_three_husks_break_a_door_together() -> void:
	await _chase(&"enemy.husk", 3)
	var held: float = await _hold(60.0, false)
	assert_true(_door.is_broken)
	assert_between(held, 15.0, 40.0)


func test_silence_makes_it_forget() -> void:
	var husks: Array[Infected] = await _chase(&"enemy.husk")
	assert_true(husks[0].state in [Infected.State.CHASE, Infected.State.ATTACK])
	await _hold(20.0, false)
	assert_true(
		husks[0].state in [Infected.State.CHASE, Infected.State.ATTACK], "it does not give up soon"
	)
	var has_lost: Callable = func() -> bool:
		return husks[0].state in [Infected.State.INVESTIGATE, Infected.State.IDLE]
	assert_true(await bot.wait_until(has_lost, 25.0), "it does in the end")
	assert_false(_door.is_broken)


func test_a_brute_breaks_a_door_with_one_charge() -> void:
	for aside: float in [0.0, -60.0, 60.0]:
		var brutes: Array[Infected] = await _chase(&"enemy.brute", 1, aside)
		var charges: Array[int] = [0]
		brutes[0].state_changed.connect(
			func(_from: Infected.State, to: Infected.State) -> void:
				charges[0] += int(to == Infected.State.ATTACK)
		)
		var held: float = await _hold(20.0, false)
		assert_lt(held, 12.0, "from %.0f to the side" % aside)
		assert_lte(charges[0], 2)
		# A second sandbox in one test needs the first one gone.
		Bot.let_go()
		sandbox.free()
		await wait_physics_frames(2)
	await open_sandbox("world/corner_shop")
