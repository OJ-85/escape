class_name RegionRunTest
extends RegionWalkTest
## Measures what it costs to sprint from the start of a region to its farthest crossing without
## gear and without a fight. The numbers say whether crossing a region is a decision.

## Between two looks at whether the player still lives.
const SHORT_LEG: int = 8
const STUCK_SECONDS: float = 8.0

## Whether the last run ended at the crossing.
var has_arrived: bool = false


## Health lost of 100. Dying counts as 100.
func cost_of_running(region: StringName, run_seed: int, hour: float) -> float:
	RegionService.current().reset()
	_open(region, run_seed)
	GameClock.set_time(3, hour)
	var crowd: RegionCrowd = RegionCrowd.new()
	crowd.setup(_fill)
	sandbox.world.add_child(crowd)
	await wait_physics_frames(3)
	await bot.navigation_settled()
	NavigationServer2D.map_set_use_async_iterations(
		sandbox.player.get_world_2d().navigation_map, false
	)
	bot.has_background_navigation = false
	Input.action_press(&"sprint")
	var way: Array[Vector2i] = _way_out()
	var health: HealthComponent = HealthComponent.of(sandbox.player)
	var full: float = health.health
	for step: int in range(SHORT_LEG, way.size() + SHORT_LEG, SHORT_LEG):
		_stop_talk()
		var cell: Vector2i = way[mini(step, way.size() - 1)]
		await bot.go_to(_plan.cell_to_world(cell), LEG_REACH, STUCK_SECONDS)
		if not is_instance_valid(sandbox.player) or health.health <= 0.0:
			break
	has_arrived = _plan.world_to_cell(sandbox.player.global_position).distance_to(way[-1]) < 4.0
	var lost: float = clampf((full - health.health) / full * 100.0, 0.0, 100.0)
	Input.action_release(&"sprint")
	sandbox.free()
	return lost


## The longest of the shortest ways to a crossing.
func _way_out() -> Array[Vector2i]:
	var here: Vector2i = _plan.start_cell()
	var from: Dictionary[Vector2i, Vector2i] = {here: here}
	var queue: Array[Vector2i] = [here]
	var index: int = 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for step: Vector2i in STEPS:
			var next: Vector2i = cell + step
			if not from.has(next) and _fill.is_walkable(next):
				from[next] = cell
				queue.append(next)
	var longest: Array[Vector2i] = [here]
	for entry: Dictionary in _plan.def.crossings:
		var goal: Vector2i = _plan.crossing_cell(StringName(entry["id"] as String))
		var way: Array[Vector2i] = _way(from, here, goal)
		if way.size() > longest.size():
			longest = way
	return longest


func _stop_talk() -> void:
	for node: Node in sandbox.find_children("*", "Npc", true, false):
		for thing: Node in node.find_children("*", "Interactable", true, false):
			(thing as Interactable).enabled = false
