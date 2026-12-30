class_name DenTest
extends ScenarioTest
## Base of the scenario tests of dens. Finds quiet ways by itself, so a den can be drawn again
## without counting cells.

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## No closer to a sleeper than this.
const CLEAR_M: float = 2.5
## A caller has better ears.
const CLEAR_OF_CALLER_M: float = 4.0
const CLEAR_OF_MINE_M: float = 1.05


func after_each() -> void:
	super()
	Content.tuning(&"world").clear_overrides()


func den() -> DenSystem:
	return DenSystem.current(get_tree())


func player() -> PlayerController:
	return sandbox.player as PlayerController


## Opens a den at its stairs, with its heart in one of its spots. "" lets the seed decide.
func open_den(id: StringName, spot: String = "") -> void:
	await _open_sandbox_of(id)
	await enter(id, &"", spot)


## With all of the den loaded, however far it goes.
func _open_sandbox_of(id: StringName) -> void:
	Content.tuning(&"world").override("stream.load_radius_m", 100.0)
	var own: String = id.get_slice(".", 2)
	var region: String = id.get_slice(".", 1)
	for title: String in ["dens/" + own, region + "/" + own, region + "/den_" + own]:
		if SandboxIndex.find(title) != "":
			await open_sandbox(title)
			return


func enter(id: StringName, by: StringName = &"", spot: String = "") -> void:
	if den().is_open():
		await leave()
	den().enter(Content.registry(&"dens").get_def(id) as DenDef, Vector2.ZERO, by, spot)
	await bot.navigation_settled()


func leave() -> void:
	Debug.execute("den leave")
	await seconds(0.3)


func inside() -> MapLocation:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id.contains(".den_"):
			return node as MapLocation
	return null


func pack() -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node is Infected and not node.is_queued_for_deletion():
			result.append(node as Infected)
	return result


func awake() -> int:
	return awake_at().size()


## The cells of those that are awake.
func awake_at() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for infected: Infected in pack():
		if infected.state != Infected.State.DORMANT:
			result.append(inside().world_to_cell(infected.global_position))
	return result


## Everything of one kind that is in the den now.
func things(script: Script) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		if node.get_script() == script and not node.is_queued_for_deletion():
			found.append(node as Node2D)
	return found


func heart() -> DenGrowth:
	for node: Node2D in things(DenGrowth):
		if (node as DenGrowth).is_heart:
			return node as DenGrowth
	return null


## The end of a way that is inside, or the one on the street.
func way(id: StringName, is_inside: bool = true) -> DenWay:
	for node: Node2D in things(DenWay):
		if (node as DenWay).way == id and (node as DenWay).is_inside() == is_inside:
			return node as DenWay
	return null


## The way to a place that keeps clear of sleepers, mines, water and growth. Empty when there
## is none.
func quiet_way(to: Vector2) -> Array[Vector2i]:
	var place: MapLocation = inside()
	var start: Vector2i = place.world_to_cell(player().global_position)
	var goal: Vector2i = place.world_to_cell(to)
	var came_from: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell in SIDES.map(func(side: Vector2i) -> Vector2i: return goal + side):
			var way_there: Array[Vector2i] = [cell]
			while came_from[way_there[0]] != way_there[0]:
				way_there.push_front(came_from[way_there[0]])
			return way_there
		for next: Vector2i in _next_to(cell):
			if not came_from.has(next) and _is_free(place.cell_to_world(next)):
				came_from[next] = cell
				queue.append(next)
	return []


func _next_to(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for side: Vector2i in SIDES:
		result.append(cell + side)
	for hole: MapMarker in inside().markers(&"den_drop"):
		if hole.cell == cell:
			var line: String = hole.text("line")
			result.append(DenLayout.find(inside(), &"den_landing", "line", line).cell)
	return result


func _is_free(at: Vector2) -> bool:
	for infected: Infected in pack():
		var clear_m: float = CLEAR_OF_CALLER_M if infected.def_id == &"enemy.caller" else CLEAR_M
		if infected.global_position.distance_to(at) <= Units.m(clear_m):
			return false
	for mine: Node in get_tree().get_nodes_in_group(MilitaryMine.GROUP):
		if (mine as MilitaryMine).global_position.distance_to(at) <= Units.m(CLEAR_OF_MINE_M):
			return false
	for water: Node2D in things(DenWater):
		if (water as DenWater).covers(at):
			return false
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = (
		Layers.bit(Layers.Category.SOLID, Layers.Level.BELOW)
		| Layers.bit(Layers.Category.LOW, Layers.Level.BELOW)
	)
	for hit: Dictionary in player().get_world_2d().direct_space_state.intersect_point(query):
		var body: Node = hit["collider"] as Node
		if not (body is MapDoor or body.get_parent() is MapDoor or body == player()):
			return false
	return true


## Throws the switch and turns the wheel at the stairs, as a careful player does first.
func make_safe() -> void:
	for node: Node2D in things(IndustrialSwitch):
		var power: IndustrialSwitch = node as IndustrialSwitch
		if power.plant.is_live(power.circuit):
			power.use()
	for node: Node2D in things(IndustrialValve):
		var valve: IndustrialValve = node as IndustrialValve
		if valve.plant.is_open(valve.line):
			valve.turn()


## Goes there so slowly that nobody hears it, and opens the doors on the way.
func sneak_to(goal: Vector2) -> bool:
	var cells: Array[Vector2i] = quiet_way(goal)
	if cells.is_empty():
		return false
	for cell: Vector2i in cells:
		if not awake_at().is_empty():
			gut.p("Awake at %s, on the way to %s" % [awake_at(), cell])
			return false
		await _open_doors(inside().cell_to_world(cell))
		if inside().cell_to_world(cell).distance_to(player().global_position) > Units.m(3.0):
			await _fall()
		if not await _creep(inside().cell_to_world(cell)):
			return false
	return true


## The next cell is far away, so the way leads down a hole.
func _fall() -> void:
	var holes: Array[Node2D] = things(DenDrop)
	var here: Vector2 = player().global_position
	holes.sort_custom(
		func(a: Node2D, b: Node2D) -> bool:
			return a.global_position.distance_to(here) < b.global_position.distance_to(here)
	)
	await bot.use(holes[0], 3.0)
	await seconds(0.3)


func _creep(goal: Vector2) -> bool:
	for _frame: int in 240:
		var here: Vector2 = player().global_position
		if here.distance_to(goal) <= 10.0:
			bot.steer(Vector2.ZERO)
			return true
		bot.steer(here.direction_to(goal) * 0.5)
		await bot.frames(1)
	bot.steer(Vector2.ZERO)
	return false


func _open_doors(near: Vector2) -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		var door: MapDoor = node as MapDoor
		if door == null or door.is_open or LevelBody.level_of(door) != Layers.Level.BELOW:
			continue
		if door.global_position.distance_to(near) < Units.m(1.2):
			await bot.use(door, 3.0)


## Clears a den for every spot of its heart, without waking anybody.
func check_quiet_ways(id: StringName) -> void:
	await _open_sandbox_of(id)
	var def: DenDef = Content.registry(&"dens").get_def(id) as DenDef
	var map: MapLocation = def.load_map().instantiate() as MapLocation
	var spots: Array[String] = DenLayout.spots(map)
	map.free()
	for spot: String in spots:
		Services.save.reset()
		den().load_state({"dens": {}, "inside": "", "door": [0.0, 0.0]})
		await seconds(0.2)
		await enter(id, &"", spot)
		make_safe()
		var viral: MeterComponent = MeterComponent.of(player(), MeterComponent.VIRAL_LOAD)
		viral.value = 0.0
		assert_true(await sneak_to(heart().global_position), "%s: gets to %s" % [id, spot])
		assert_eq(awake_at(), [] as Array[Vector2i], "%s: unheard on the way to %s" % [id, spot])
		assert_true(await bot.use(heart()), spot)
		await seconds(0.5)
		assert_true(den().state_of(id).is_cleared, "%s: cleared in %s" % [id, spot])
		assert_lt(viral.value, 25.0, "a quiet visit costs less than one threshold")
