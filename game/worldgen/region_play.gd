class_name RegionPlay
extends PlayScene
## Plays a run in a region. Register region_play.tscn as `play` in the `scenes` slot, with the
## region of a new run in `params.region`.

const SCENE: String = "res://game/worldgen/region_play.tscn"

var plan: RegionPlan = null
var fill: RegionFill = null
var crowd: RegionCrowd = null
var stock: RegionStock = RegionStock.new()


## The region that is open, or null in menus, sandboxes and other maps.
static func current(tree: SceneTree) -> RegionPlay:
	return tree.current_scene as RegionPlay


## Makes new runs start in a region until the game is closed. For the console and for tests.
static func play_instead(region_id: StringName) -> void:
	var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	entry.resource_path = SCENE
	entry.params = {"region": String(region_id)}


func prepare(report: Callable) -> void:
	var service: RegionService = RegionService.current()
	if service.region_id == &"":
		var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
		service.region_id = StringName(entry.params["region"] as String)
	var moves: Array[StringName] = []
	var events: RegionEvents = Events.domain(&"regions") as RegionEvents
	var note: Callable = func(id: StringName, _move: RegionMove) -> void: moves.append(id)
	events.region_moved.connect(note)
	plan = service.plan_of(service.region_id)
	events.region_moved.disconnect(note)
	await _next(report, 0.2)
	fill = RegionFill.new(plan, Rng.run_seed)
	await _next(report, 0.4)
	RegionBuilder.build(fill, self)
	await _next(report, 0.5)
	var locations: Array[MapLocation] = []
	locations.assign(find_children("*", "MapLocation", true, false))
	await stock.fill(get_tree(), plan.def, locations)
	await ShaderWarmup.run(get_tree())
	await _next(report, 0.8)
	var arrival: Vector2i = -Vector2i.ONE
	if service.arriving_by != &"":
		arrival = plan.crossing_cell(service.arriving_by)
	player_position = plan.cell_to_world(plan.start_cell() if arrival.x < 0 else arrival)
	var streamer: WorldStreamer = WorldStreamer.current(get_tree())
	streamer.load_now(player_position)
	crowd = RegionCrowd.new()
	crowd.name = "RegionCrowd"
	crowd.setup(fill)
	world.add_child(crowd)
	await _next(report, 0.9)
	super(report)
	if arrival.x >= 0:
		# The save still has the player on the other side.
		player.call(&"place", player_position, Layers.Level.STREET)
	service.arriving_by = &""
	streamer.load_now(player.global_position)
	_remove_strangers()
	# A den or a boat that was saved with the player in it opens in the next two frames.
	await _next(report, 1.0)
	await _next(report, 1.0)
	_rescue_from_nowhere()
	events.region_entered.emit(service.region_id)
	if not moves.is_empty():
		Events.ui.toast_requested.emit(&"worldgen.moved", {})


## Lets the loading screen draw.
func _next(report: Callable, share: float) -> void:
	report.call(share)
	await get_tree().process_frame


## Things that were dropped in another region are part of the save, but not of this world.
## They keep their state and are there again when the player goes back.
func _remove_strangers() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.SAVEABLE):
		var entity: Node2D = node.get_parent() as Node2D
		var is_made_in_play: bool = (node as Saveable).respawn_scene != ""
		if is_made_in_play and not plan.def.bounds().has_point(entity.global_position):
			entity.queue_free()


## A save can hold a player who stands on no map, when something about their place has changed or
## went wrong. They wake beside their bed instead, or where the region begins.
func _rescue_from_nowhere() -> void:
	if is_on_ground(player.global_position):
		return
	push_warning("The player was saved at %s, where nothing is" % player.global_position)
	var at: Vector2 = player_position
	var level: Layers.Level = Layers.Level.STREET
	var death: DeathSystem = DeathSystem.current(get_tree())
	if death != null and death.wake_region == plan.def.id and is_on_ground(death.wake_at):
		at = death.wake_at
		level = death.wake_level
	player.call(&"place", at, level)
	WorldStreamer.current(get_tree()).load_now(at)


## Whether some map of the world covers a point.
func is_on_ground(at: Vector2) -> bool:
	return get_tree().get_nodes_in_group(MapLocation.GROUP).any(
		func(node: Node) -> bool: return (node as MapLocation).bounds().has_point(at)
	)
