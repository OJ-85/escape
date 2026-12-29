extends ScenarioTest
## The three dens of Brennock can each be broken without waking anybody.

## Corners of a way that keeps clear of every sleeper.
const HOTEL: Array[Vector2i] = [
	Vector2i(2, 4),
	Vector2i(3, 11),
	Vector2i(1, 12),
	Vector2i(1, 18),
	Vector2i(18, 18),
	Vector2i(32, 19),
	Vector2i(34, 17),
]
const SUBWAY: Array[Vector2i] = [
	Vector2i(1, 2),
	Vector2i(15, 3),
	Vector2i(26, 2),
	Vector2i(26, 4),
	Vector2i(33, 5),
	Vector2i(34, 9),
	Vector2i(33, 14),
	Vector2i(38, 15),
	Vector2i(40, 16),
	Vector2i(40, 19),
	Vector2i(44, 19),
]
const HOSPITAL: Array[Vector2i] = [
	Vector2i(4, 2),
	Vector2i(8, 3),
	Vector2i(8, 5),
	Vector2i(14, 5),
	Vector2i(14, 3),
	Vector2i(19, 3),
	Vector2i(25, 2),
	Vector2i(28, 3),
	Vector2i(33, 2),
	Vector2i(33, 24),
]


func test_the_laundry_can_be_cleared_unheard() -> void:
	await _sneak_through("hotel", HOTEL)


func test_the_platforms_can_be_cleared_unheard() -> void:
	await _sneak_through("subway", SUBWAY)


func test_the_morgue_can_be_cleared_unheard() -> void:
	await _sneak_through("hospital", HOSPITAL)


func _sneak_through(den: String, way: Array[Vector2i]) -> void:
	await open_sandbox("brennock/" + den)
	await bot.navigation_settled()
	var system: DenSystem = DenSystem.current(get_tree())
	var inside: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	for cell: Vector2i in way:
		if not await _sneak(inside.cell_to_world(cell), 40.0):
			fail_test("stuck at %s on the way to %s" % [_cell_of(inside), cell])
			return
	assert_eq(_awake(), [] as Array[String], "unheard")
	assert_true(await bot.use(_heart()))
	await seconds(0.5)
	assert_true(system.state_of(StringName("den.brennock." + den)).is_cleared)


func _cell_of(inside: MapLocation) -> Vector2i:
	return inside.world_to_cell(sandbox.player.global_position)


func _awake() -> Array[String]:
	var result: Array[String] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and infected.state != Infected.State.DORMANT:
			result.append("%s at %s" % [infected.def_id, infected.global_position / 32.0])
	return result


func _heart() -> DenGrowth:
	for node: Node in get_tree().get_nodes_in_group(DenGrowth.GROUP):
		if (node as DenGrowth).is_heart:
			return node as DenGrowth
	return null


## Walks slowly along the path and opens the doors on it, so that nobody hears it.
func _sneak(goal: Vector2, time_limit: float) -> bool:
	for frame: int in roundi(time_limit * 60.0):
		var here: Vector2 = sandbox.player.global_position
		if here.distance_to(goal) <= 14.0:
			bot.steer(Vector2.ZERO)
			return true
		if frame % 30 == 0:
			await _open_doors()
		var next: Vector2 = goal
		for corner: Vector2 in bot.path_to(goal):
			if corner.distance_to(here) > 6.0:
				next = corner
				break
		bot.steer(here.direction_to(next) * 0.5)
		await bot.frames(1)
	return false


func _open_doors() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		var door: MapDoor = node as MapDoor
		if door == null or door.is_open or LevelBody.level_of(door) != Layers.Level.BELOW:
			continue
		if door.global_position.distance_to(sandbox.player.global_position) < Units.m(1.6):
			await bot.use(door, 3.0)
