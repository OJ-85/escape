extends ScenarioTest
## Dens: in and out, cleared quietly, woken by noise, and kept by a save.

const CLINIC: StringName = &"den.millrace.clinic"
const STATION: StringName = &"den.millrace.station"
const STATION_WAY: Array[Vector2i] = [
	Vector2i(3, 8),
	Vector2i(6, 11),
	Vector2i(8, 13),
	Vector2i(10, 14),
	Vector2i(17, 14),
	Vector2i(19, 16),
	Vector2i(22, 15),
	Vector2i(23, 13)
]
const QUIET_WAY: Array[Vector2i] = [
	Vector2i(3, 7),
	Vector2i(5, 10),
	Vector2i(8, 11),
	Vector2i(9, 9),
	Vector2i(14, 9),
	Vector2i(16, 14),
	Vector2i(26, 14),
	Vector2i(27, 12)
]


func _den() -> DenSystem:
	return DenSystem.current(get_tree())


func _player() -> PlayerController:
	return sandbox.player as PlayerController


func _open() -> void:
	await open_sandbox("dens/clinic")
	await bot.navigation_settled()


func _pack() -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node is Infected:
			result.append(node as Infected)
	return result


func _awake() -> int:
	return (
		_pack()
		. filter(func(infected: Infected) -> bool: return infected.state != Infected.State.DORMANT)
		. size()
	)


func _thing(group_script: Script) -> Node2D:
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		if node.get_script() == group_script:
			return node as Node2D
	return null


func _heart() -> DenGrowth:
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		if node is DenGrowth and (node as DenGrowth).is_heart:
			return node as DenGrowth
	return null


## The middle of a cell of the den.
func _cell(cell: Vector2i) -> Vector2:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		return (node as MapLocation).cell_to_world(cell)
	return Vector2.INF


## Walks slowly along the path, so that nobody hears it.
func _sneak(goal: Vector2, reach: float, time_limit: float) -> bool:
	for _frame: int in roundi(time_limit * 60.0):
		var here: Vector2 = _player().global_position
		if here.distance_to(goal) <= reach:
			bot.steer(Vector2.ZERO)
			return true
		var path: PackedVector2Array = bot.path_to(goal)
		var next: Vector2 = goal
		for corner: Vector2 in path:
			if corner.distance_to(here) > 6.0:
				next = corner
				break
		bot.steer(here.direction_to(next) * 0.5)
		await bot.frames(1)
	return false


## Opens the doors that are within reach, as quietly as they go.
func _open_doors() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		var door: MapDoor = node as MapDoor
		if door == null or door.is_open or LevelBody.level_of(door) != Layers.Level.BELOW:
			continue
		if door.global_position.distance_to(_player().global_position) < Units.m(2.0):
			await bot.use(door, 3.0)


func test_the_way_in_and_out() -> void:
	await open_sandbox("dens/clinic")
	var stairs: Vector2 = _player().global_position
	assert_eq(LevelBody.level_of(_player()), Layers.Level.BELOW)
	assert_true(_den().is_open())
	await bot.navigation_settled()
	assert_true(await bot.use(TraversalLink.nearest(get_tree(), stairs, Layers.Level.BELOW, 64.0)))
	assert_true(
		await bot.wait_until(
			func() -> bool: return LevelBody.level_of(_player()) == Layers.Level.STREET, 5.0
		)
	)
	await seconds(0.3)
	assert_false(_den().is_open(), "the inside goes away")
	assert_eq(_pack().size(), 0, "and the pack with it")
	assert_lt(_player().global_position.distance_to(Vector2.ZERO), Units.m(2.0))
	assert_true(await bot.use(_thing(DenEntrance)))
	await seconds(0.3)
	assert_true(_den().is_open(), "down again by the stairs")
	assert_gt(_pack().size(), 0)


func test_the_air_is_foul_until_the_den_is_dead() -> void:
	await _open()
	var viral: MeterComponent = MeterComponent.of(_player(), MeterComponent.VIRAL_LOAD)
	await seconds(4.0)
	assert_gt(viral.value, 0.1)
	for infected: Infected in _pack():
		HealthComponent.of(infected).apply_damage(DamageInfo.create(10000.0, DamageInfo.FALL))
	_den().break_den()
	await seconds(0.5)
	assert_true(_den().state_of(CLINIC).is_cleared)
	var before: float = viral.value
	await seconds(2.0)
	assert_almost_eq(viral.value, before, 0.001)


func test_a_den_is_cleared_by_stealth() -> void:
	await _open()
	watch_signals(DenEvents.bus())
	var viral: MeterComponent = MeterComponent.of(_player(), MeterComponent.VIRAL_LOAD)
	var heart: DenGrowth = _heart()
	# Along the walls, away from the sleepers.
	for cell: Vector2i in QUIET_WAY:
		assert_true(await _sneak(_cell(cell), 14.0, 30.0), "gets to %s" % cell)
	assert_eq(_awake(), 0, "unheard")
	assert_true(await bot.use(heart))
	await seconds(0.5)
	assert_signal_emitted(DenEvents.bus(), "den_cleared")
	assert_signal_not_emitted(DenEvents.bus(), "den_woke")
	assert_eq(_den().pack_left(), 0, "they died asleep")
	assert_eq(HealthComponent.of(_player()).health, 100.0)
	assert_lt(viral.value, 25.0, "a quiet visit costs less than one threshold")
	assert_gt(InventoryComponent.of(_player()).count_of(&"item.bloom"), 0)


func test_the_station_can_be_cleared_unheard_too() -> void:
	await open_sandbox("dens/station")
	await bot.navigation_settled()
	for cell: Vector2i in STATION_WAY:
		assert_true(await _sneak(_cell(cell), 14.0, 30.0), "gets to %s" % cell)
		await _open_doors()
	assert_eq(_awake(), 0, "unheard")
	assert_true(await bot.use(_heart()))
	await seconds(0.5)
	assert_true(_den().state_of(STATION).is_cleared)


func test_noise_wakes_the_den() -> void:
	await _open()
	HealthComponent.of(_player()).invulnerable = true
	watch_signals(DenEvents.bus())
	assert_eq(_awake(), 0)
	NoiseEmitter.of(_player()).emit_noise(&"noise.gunshot")
	await seconds(0.2)
	assert_signal_emitted(DenEvents.bus(), "den_woke")
	assert_gt(_awake(), 5, "all but those that lie in wait")
	assert_true(
		await bot.wait_until(
			func() -> bool:
				return _pack().any(
					func(infected: Infected) -> bool: return infected.state == Infected.State.ATTACK
				),
			40.0
		),
		"and they find the player"
	)
	_den().break_den()
	assert_gt(_den().pack_left(), 3, "cutting the heart does not kill those that are awake")
	assert_false(_den().state_of(CLINIC).is_cleared)


func test_a_breaker_brings_light_and_trouble() -> void:
	await _open()
	var breaker: DenBreaker = _thing(DenBreaker) as DenBreaker
	assert_true(await bot.use(breaker))
	assert_true(_den().is_lit(breaker.global_position), "light")
	assert_gt(_awake(), 0, "it wakes who sleeps in it")
	assert_gt(_den().unrest.value, 0.0, "and it is loud")
	await seconds(Content.tuning(&"dens").number("breaker.lit_seconds") + 0.2)
	assert_false(_den().is_lit(breaker.global_position), "it trips")


func test_a_save_inside_a_den_opens_there_again() -> void:
	await _open()
	_den().state_of(CLINIC).is_broken = true
	var at: Vector2 = _player().global_position
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_den().save_state()))
	_den().load_state(saved)
	await seconds(0.3)
	assert_true(_den().is_open())
	assert_true(_den().state_of(CLINIC).is_broken)
	assert_eq(_player().global_position, at)
	assert_gt(_pack().size(), 0)
