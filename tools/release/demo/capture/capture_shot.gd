class_name CaptureShot
extends RefCounted
## One shot of the trailer or one screenshot: where, when, who is there, what the player does
## and how the camera moves. The format is in docs/store/capture.md.

## The keys of a shot file. `steps` and `commands` are those of a bot scenario.
const KEYS: Array[String] = [
	"about",
	"seed",
	"day",
	"hour",
	"place",
	"player",
	"level",
	"commands",
	"enemies",
	"steps",
	"camera",
	"display",
	"warm_up",
	"seconds",
	"still",
	"weather"
]

var id: String = ""
var data: Dictionary = {}

var _tree: SceneTree = null
var _place: MapLocation = null
var _bot: Bot = null


static func from_file(path: String, tree: SceneTree) -> CaptureShot:
	var shot: CaptureShot = CaptureShot.new()
	shot.id = path.get_file().get_basename()
	shot._tree = tree
	shot._bot = Bot.new(tree)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		shot.data = parsed as Dictionary
	else:
		push_error("%s is not a JSON object" % path)
	for key: String in shot.data:
		if key not in KEYS:
			push_error("%s: unknown key '%s'" % [path, key])
	return shot


## Opens a run of the real game and puts everybody in their places.
func prepare() -> void:
	# The town must be the same in every take, and nothing may wait for a real clock.
	ProjectSettings.set_setting("navigation/world/region_use_async_iterations", false)
	Settings.set_value(&"setting.interface.tutorial", false)
	# The trailer has music of its own, which must not stop at every cut.
	Settings.set_value(&"setting.audio.music", 0.0)
	if data.has("camera"):
		Content.tuning(&"world").override("stream.load_radius_m", 150.0)
	GameFlow.force(GameFlow.State.MENU)
	var flow: FlowService = Services.other(&"flow") as FlowService
	await flow.new_game(&"slot_1", int(data.get("seed", 1.0) as float))
	flow.autosave.stop()
	_place = _find_place("location.millrace.%s" % data["place"])
	var level: Layers.Level = Layers.Level[(data.get("level", "street") as String).to_upper()]
	var player: Node2D = _bot.player
	HealthComponent.of(player).invulnerable = true
	player.call(&"place", at(data["player"] as Array), level)
	WorldStreamer.current(_tree).load_now(player.global_position)
	GameClock.set_time(int(data.get("day", 2.0) as float), data.get("hour", 12.0) as float)
	_clear_street()
	var weather: Array = data.get("weather", [0.0, 0.0])
	Debug.enabled = true
	Debug.execute("sky %s %s" % [weather[0], weather[1]])
	await _bot.frames(4)
	WorldStreamer.current(_tree).load_now(player.global_position)
	for line: String in data.get("commands", []):
		print("> %s: %s" % [line, Debug.execute(line)])
	# So that no news of the field guide lies over the shot.
	for enemy: Dictionary in data.get("enemies", []):
		Debug.execute("guide meet %s" % enemy["type"])
	_show_display(data.get("display", true) as bool)


## The infected of the shot. They come last, so that they do not wander off while the radio talks.
func bring_enemies() -> void:
	GameClock.set_time(GameClock.day(), data.get("hour", 12.0) as float)
	var player: Node2D = _bot.player
	for enemy: Dictionary in data.get("enemies", []):
		var infected: Infected = InfectedSystem.current(_tree).spawn(
			StringName("enemy." + (enemy["type"] as String)),
			at(enemy["at"] as Array),
			LevelBody.level_of(player)
		)
		if enemy.get("hunts", false) as bool:
			infected.look_at(player.global_position)
			infected.perception.last_known = player.global_position
			infected.set_state(Infected.State.CHASE)


## A cell of the place, in the world.
func at(cell: Array) -> Vector2:
	var corner: Vector2 = _place.cell_to_world(Vector2i.ZERO)
	return corner + Vector2(cell[0] as float, cell[1] as float) * Units.PER_METRE


## Lets the player act. Not awaited: the camera decides how long the shot is.
func act() -> void:
	var steps: Array = []
	for step: Dictionary in data.get("steps", []):
		var there: Dictionary = step.duplicate()
		if there.has("at"):
			var point: Vector2 = at(there["at"] as Array) / Units.PER_METRE
			there.erase("at")
			there["at_m"] = [point.x, point.y]
		steps.append(there)
	var problem: String = await CaptureActor.new(steps, _tree).act()
	if problem != "":
		print("The player stopped: %s" % problem)


func seconds() -> float:
	return data.get("seconds", 5.0)


## A camera that moves through the points of the shot, or null for the one of the player.
func add_camera() -> CapturePath:
	if not data.has("camera"):
		return null
	var path: CapturePath = CapturePath.new()
	for point: Dictionary in data["camera"]:
		path.add_point(
			point["t"] as float, at(point["at"] as Array), point.get("zoom", 1.0) as float
		)
	_tree.current_scene.add_child(path)
	path.make_current()
	return path


func _find_place(location_id: String) -> MapLocation:
	for node: Node in _tree.get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == StringName(location_id):
			return node as MapLocation
	push_error("Seed %s has no %s" % [data.get("seed", 1), location_id])
	return _tree.get_first_node_in_group(MapLocation.GROUP) as MapLocation


## Only the infected of the shot are in it, so that no take fails because of a passer-by.
func _clear_street() -> void:
	for node: Node in _tree.get_nodes_in_group(Groups.INFECTED):
		if not data.has("enemies"):
			return
		node.queue_free()


func _show_display(is_shown: bool) -> void:
	for layer: Node in _tree.current_scene.find_children("*", "CanvasLayer", true, false):
		if not is_shown and (layer as CanvasLayer).layer >= 1:
			(layer as CanvasLayer).visible = false
