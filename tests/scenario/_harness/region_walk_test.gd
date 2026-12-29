class_name RegionWalkTest
extends ScenarioTest
## Base of tests in which a bot walks through a whole region, from its start to every crossing,
## den door, person, hideout board and story marker on the street. The streets themselves are
## tested, so the bot is never carried. What a place holds upstairs or below is tested elsewhere.
##
## The ground is only there near the player, so the way is planned over the cells of the region
## and walked in legs.

const LEG_CELLS: int = 15
const LEG_REACH: float = 48.0
const LEG_SECONDS: float = 25.0
## The things stand on furniture and in corners, so near is good enough.
const NEAR_CELLS: int = 2
const TYPES: Array[StringName] = [&"crossing", &"den", &"hideout", &"marker", &"spawn"]
const STEPS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _plan: RegionPlan = null
var _fill: RegionFill = null


func after_each() -> void:
	Content.tuning(&"player").clear_overrides()
	NavigationServer2D.map_set_use_async_iterations(get_tree().root.world_2d.navigation_map, true)
	super()


## Fails for every goal that cannot be reached on foot.
func walk_through(region: StringName, run_seed: int) -> void:
	await open_region(region, run_seed)
	var left: PackedStringArray = await visit_all()
	assert_eq(left, PackedStringArray(), "%s, seed %d: no way there" % [region, run_seed])


## Goes everywhere, always to what is nearest. Returns what is left when it gets stuck.
func visit_all() -> PackedStringArray:
	var goals: Dictionary[String, Vector2i] = _goals()
	assert_gt(goals.size(), 0, "there are places to go to")
	while not goals.is_empty():
		var goal: String = await _walk_to_nearest(goals)
		if goal == "":
			break
		goals.erase(goal)
	return PackedStringArray(goals.keys())


func open_region(region: StringName, run_seed: int) -> void:
	_open(region, run_seed)
	await wait_physics_frames(3)
	HealthComponent.of(sandbox.player).invulnerable = true
	# The engine would rebuild the walkable area in real time, but headless frames take almost
	# none. It has to be built once before this can be turned off.
	await bot.navigation_settled()
	NavigationServer2D.map_set_use_async_iterations(
		sandbox.player.get_world_2d().navigation_map, false
	)
	bot.has_background_navigation = false
	Content.tuning(&"player").override("sprint.stamina_per_second", 0.0)
	Input.action_press(&"sprint")


func _open(region: StringName, run_seed: int) -> void:
	sandbox = Bot.load_sandbox("worldgen/region")
	sandbox.set(&"region_id", region)
	sandbox.run_seed = run_seed
	add_child_autofree(sandbox)
	bot = Bot.new(get_tree())
	_plan = sandbox.get(&"plan") as RegionPlan
	_fill = sandbox.get(&"fill") as RegionFill


## The cells to visit, by a name that says what is there.
func _goals() -> Dictionary[String, Vector2i]:
	var goals: Dictionary[String, Vector2i] = {}
	for node: Node in sandbox.find_children("*", "MapLocation", true, false):
		var location: MapLocation = node as MapLocation
		for type: StringName in TYPES:
			for marker: MapMarker in location.markers(type):
				var is_wanted: bool = type != &"spawn" or marker.props.has("npc")
				if is_wanted and marker.level == Layers.Level.STREET:
					goals["%s %s" % [type, marker.save_id]] = _plan.world_to_cell(
						marker.global_position()
					)
	return goals


## Returns which goal it reached, or nothing. It says itself where it got stuck.
func _walk_to_nearest(goals: Dictionary[String, Vector2i]) -> String:
	var here: Vector2i = _plan.world_to_cell(sandbox.player.global_position)
	var from: Dictionary[Vector2i, Vector2i] = {here: here}
	var queue: Array[Vector2i] = [here]
	var index: int = 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for goal: String in goals:
			var off: Vector2i = (goals[goal] - cell).abs()
			if maxi(off.x, off.y) <= NEAR_CELLS and _sees(cell, goals[goal]):
				return goal if await _walk(_way(from, here, cell), goal) else ""
		for step: Vector2i in STEPS:
			var next: Vector2i = cell + step
			if not from.has(next) and _fill.is_walkable(next):
				from[next] = cell
				queue.append(next)
	return ""


## A thing on the other side of a wall has not been reached.
func _sees(cell: Vector2i, goal: Vector2i) -> bool:
	while cell != goal:
		cell += (goal - cell).sign()
		if cell != goal and not _fill.is_walkable(cell):
			return false
	return true


func _way(from: Dictionary[Vector2i, Vector2i], here: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var way: Array[Vector2i] = [goal]
	while way[-1] != here:
		way.append(from[way[-1]])
	way.reverse()
	return way


func _walk(way: Array[Vector2i], goal: String) -> bool:
	for step: int in range(LEG_CELLS, way.size() + LEG_CELLS, LEG_CELLS):
		_clear_streets()
		var cell: Vector2i = way[mini(step, way.size() - 1)]
		if not await bot.go_to(_plan.cell_to_world(cell), LEG_REACH, LEG_SECONDS):
			var at: Vector2i = _plan.world_to_cell(sandbox.player.global_position)
			gut.p("stuck at %s on the way to %s, for %s" % [at, cell, goal])
			return false
	return true


## This is about the streets. Fights and lockpicking have tests of their own.
func _clear_streets() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	# Named people are no units of this system, so only those who attack are cleared away.
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		HealthComponent.of(node).apply_damage(DamageInfo.create(1000.0, DamageInfo.BLUNT))
	# The bot uses what stands in its way, and would never get out of a conversation.
	for node: Node in sandbox.find_children("*", "Npc", true, false):
		for thing: Node in node.find_children("*", "Interactable", true, false):
			(thing as Interactable).enabled = false
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		if (node as MapDoor).is_locked:
			(node as MapDoor).unlock()
