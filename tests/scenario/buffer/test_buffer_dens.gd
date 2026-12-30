extends DenTest
## The dens of The Buffer: all three can be broken without waking anybody, and each has a trick.

const WARD: StringName = &"den.buffer.isolation_ward"
const GALLERIES: StringName = &"den.buffer.mine_galleries"
const DRAIN: StringName = &"den.buffer.storm_drain"


func test_the_ward_can_be_cleared_unheard() -> void:
	await check_quiet_ways(WARD)


func test_the_galleries_can_be_cleared_unheard() -> void:
	await check_quiet_ways(GALLERIES)


func test_the_drain_can_be_cleared_unheard() -> void:
	await check_quiet_ways(DRAIN)


func test_everybody_in_the_ward_lies_behind_a_door() -> void:
	await open_den(WARD, "row")
	var doors: int = 0
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		if node is MapDoor and not (node as MapDoor).is_open:
			doors += 1
	assert_gt(doors, 20, "one for each cell")
	var corridors: Array[Rect2i] = [Rect2i(10, 8, 37, 2), Rect2i(10, 22, 37, 2)]
	for infected: Infected in pack():
		var cell: Vector2i = inside().world_to_cell(infected.global_position)
		for corridor: Rect2i in corridors:
			assert_false(corridor.has_point(cell), "nobody sleeps in a corridor: %s" % cell)


func test_a_mine_in_the_galleries_hurts_whoever_sleeps_beside_it() -> void:
	await open_den(GALLERIES, "powder")
	var health: float = _health_of_pack()
	var mines: Array[Node] = get_tree().get_nodes_in_group(MilitaryMine.GROUP)
	assert_gt(mines.size(), 12)
	for mine: Node in mines:
		(mine as MilitaryMine).trigger(0.1)
	await seconds(1.0)
	assert_lt(_health_of_pack(), health, "mines do not ask who treads on them")
	assert_gt(awake(), 0, "and everybody hears them")


func _health_of_pack() -> float:
	var sum: float = 0.0
	for infected: Infected in pack():
		sum += HealthComponent.of(infected).health
	return sum


func test_nobody_climbs_back_up_the_drain() -> void:
	await open_den(DRAIN, "silt")
	for infected: Infected in pack():
		infected.queue_free()
	await seconds(0.2)
	var stairs: Vector2 = player().global_position
	assert_true(await sneak_to(heart().global_position), "down two steps or one")
	assert_eq(quiet_way(stairs), [] as Array[Vector2i], "the manhole is out of reach")
	assert_true(await sneak_to(way(&"outfall").global_position), "but there is the river")
	assert_true(await bot.use(way(&"outfall"), 3.0))
	await seconds(0.3)
	assert_false(den().is_open())
