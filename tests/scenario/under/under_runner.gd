class_name UnderRunner
extends RefCounted
## Plays the gallery below the Line as somebody who knows the way would.

const BACK_M: float = 8.0

var bot: Bot = null
var system: UnderSystem = null


func _init(with_bot: Bot) -> void:
	bot = with_bot
	system = UnderSystem.current(bot.tree)


func location() -> MapLocation:
	for node: Node in bot.tree.get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == &"location.coldwater.under_gallery":
			return node as MapLocation
	return null


func fall(number: int) -> UnderFall:
	for node: Node in bot.tree.get_nodes_in_group(UnderFall.GROUP):
		if (node as UnderFall).number == number:
			return node as UnderFall
	return null


func hatch() -> Node2D:
	for node: Node in bot.tree.get_nodes_in_group(Groups.ENTITY):
		if node is UnderHatch:
			return node as Node2D
	return null


func kill_infected() -> void:
	for infected: Infected in system.infected_inside():
		HealthComponent.of(infected).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))


func hunters() -> Array[Infected]:
	var here: Vector2 = bot.player.global_position
	var result: Array[Infected] = system.infected_inside().filter(
		func(infected: Infected) -> bool:
			if infected.state in [Infected.State.DORMANT, Infected.State.IDLE]:
				return false
			return infected.global_position.distance_to(here) < Units.m(9.0)
	)
	result.sort_custom(
		func(a: Infected, b: Infected) -> bool:
			return (
				a.global_position.distance_squared_to(here)
				< b.global_position.distance_squared_to(here)
			)
	)
	return result


## Walks on until somebody comes, deals with them, and binds what bleeds.
func advance_to(point: Vector2, reach: float, time_limit: float) -> bool:
	bot.interrupted = func() -> bool: return not hunters().is_empty()
	var arrived: bool = false
	for _round: int in 14:
		while not hunters().is_empty() and not is_dead():
			if not await bot.fight(hunters()[0], 25.0, 0.8):
				break
		if is_dead():
			break
		if HealthComponent.of(bot.player).health < 65.0:
			await bot.press(&"quick_heal")
			await bot.seconds(4.0)
		arrived = await bot.go_to(point, reach, time_limit)
		if arrived:
			break
	bot.interrupted = Callable()
	return arrived


func is_dead() -> bool:
	return HealthComponent.of(bot.player).is_dead()


## Like open_fall, with everybody awake who wants to be.
func fight_open(number: int) -> bool:
	var stand: Vector2 = _fall_at(number) + Vector2(-Units.m(1.4), Units.m(0.5))
	if not await advance_to(stand, 14.0, 40.0):
		return false
	return await open_fall(number)


## Sets the charge, steps back and waits for the blast.
func open_fall(number: int, waits: bool = true) -> bool:
	var marker: Vector2 = _fall_at(number)
	if not await bot.go_to(marker + Vector2(-Units.m(1.4), Units.m(0.5)), 14.0, 40.0):
		return false
	var stones: UnderFall = fall(number)
	if stones == null or not await bot.use(stones, 10.0):
		return false
	if not waits:
		return true
	await bot.go_to(marker + Vector2(-Units.m(BACK_M), 0.0), 12.0, 8.0)
	return await bot.wait_until(func() -> bool: return system.is_blown(number), 10.0)


## Runs for the ladder in front of the falling roof. Returns the seconds from the blast until the
## player is out, or -1.
func run_for_it(sprints: bool = true) -> float:
	var start: int = Engine.get_physics_frames()
	if sprints:
		Input.action_press(&"sprint")
	var way: Curve2D = system.path()
	for index: int in range(1, way.point_count):
		if not await bot.go_to(way.get_point_position(index), 40.0, 20.0):
			break
	Input.action_release(&"sprint")
	var ladder: Node2D = hatch()
	if ladder == null or HealthComponent.of(bot.player).is_dead():
		return -1.0
	if not await bot.use(ladder, 6.0):
		return -1.0
	return float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second


func _fall_at(number: int) -> Vector2:
	for marker: MapMarker in location().markers(&"under_fall"):
		if marker.text("n").to_int() == number:
			return marker.global_position()
	return Vector2.INF
