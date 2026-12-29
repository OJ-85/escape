extends ScenarioTest
## The two dens without a boss: both can be broken without a fight, by whoever goes slowly.

const SAWMILL_WAY: Array[Vector2i] = [
	Vector2i(5, 3),
	Vector2i(8, 4),
	Vector2i(12, 8),
	Vector2i(13, 10),
	Vector2i(17, 13),
	Vector2i(22, 13),
	Vector2i(26, 12),
	Vector2i(31, 15),
]
const CREAMERY_WAY: Array[Vector2i] = [
	Vector2i(3, 11),
	Vector2i(5, 13),
	Vector2i(8, 13),
	Vector2i(12, 14),
	Vector2i(20, 14),
	Vector2i(23, 13),
	Vector2i(28, 12),
	Vector2i(34, 10),
]


func _den() -> DenSystem:
	return DenSystem.current(get_tree())


func _cell(cell: Vector2i) -> Vector2:
	var place: MapLocation = get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	return place.cell_to_world(cell)


func _things(kind: Script) -> Array[Node2D]:
	var result: Array[Node2D] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		if is_instance_of(node, kind) and LevelBody.level_of(node) == Layers.Level.BELOW:
			result.append(node as Node2D)
	return result


## Walks slowly along the path, so that nobody hears it.
func _sneak(goal: Vector2, time_limit: float) -> bool:
	for _frame: int in roundi(time_limit * 60.0):
		var here: Vector2 = sandbox.player.global_position
		if here.distance_to(goal) <= 14.0:
			bot.steer(Vector2.ZERO)
			return true
		var next: Vector2 = goal
		for corner: Vector2 in bot.path_to(goal):
			if corner.distance_to(here) > 6.0:
				next = corner
				break
		bot.steer(here.direction_to(next) * 0.5)
		await bot.frames(1)
	return false


func _clear_quietly(den_name: String, way: Array[Vector2i]) -> void:
	await open_sandbox("coldwater/den_%s" % den_name)
	await bot.navigation_settled()
	for cell: Vector2i in way:
		assert_true(await _sneak(_cell(cell), 30.0), "gets to %s" % cell)
		for door: Node2D in _things(MapDoor):
			var is_near: bool = (
				door.global_position.distance_to(sandbox.player.global_position) < Units.m(2.0)
			)
			if is_near and not (door as MapDoor).is_open:
				await bot.use(door, 3.0)
	var awake: int = 0
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		awake += int((node as Infected).state != Infected.State.DORMANT)
	assert_eq(awake, 0, "unheard")
	var heart: Node2D = null
	for growth: Node2D in _things(DenGrowth):
		if (growth as DenGrowth).is_heart:
			heart = growth
	assert_true(await bot.use(heart, 12.0))
	await seconds(0.5)
	assert_true(_den().state_of(StringName("den.coldwater.%s" % den_name)).is_cleared)


func test_the_sawmill_cellar_can_be_cleared_unheard() -> void:
	await _clear_quietly("sawmill", SAWMILL_WAY)


func test_the_cold_store_can_be_cleared_unheard() -> void:
	await _clear_quietly("creamery", CREAMERY_WAY)
