extends Node
## Looks down on one place of Brennock. `params` give the "place" or "den", the "level", the "hour",
## the "zoom" and "at": the cell in the middle of the picture. Left out, the place fills it.
## "lit" switches on the floodlight of that circuit in the Roost.

const SANDBOX: PackedScene = preload("res://game/core/sandbox/sandbox.tscn")
const PLACES: String = "res://content/locations/brennock/%s.tscn"
const DENS: String = "res://content/dens/brennock/%s.tscn"


func golden_setup(params: Dictionary) -> void:
	var sandbox: Sandbox = SANDBOX.instantiate()
	var path: String = DENS % params["den"] if params.has("den") else PLACES % params["place"]
	var map: MapLocation = (load(path) as PackedScene).instantiate() as MapLocation
	sandbox.add_child(map)
	sandbox.start_hour = params.get("hour", 12.0)
	sandbox.spawn_player = false
	sandbox.show_hud = false
	Content.tuning(&"world").override("stream.load_radius_m", 400.0)
	add_child(sandbox)
	var level: Layers.Level = Layers.Level[(params.get("level", "street") as String).to_upper()]
	var streamer: WorldStreamer = WorldStreamer.current(get_tree())
	var at: Array = params.get("at", [map.size_cells.x / 2.0, map.size_cells.y / 2.0])
	var middle: Vector2 = Vector2(at[0] as float, at[1] as float) * Units.PER_METRE
	streamer.load_now(middle)
	# Usually the level of the player, whom these pictures do not have.
	streamer.call(&"_set_view_level", level)
	Content.tuning(&"world").clear_overrides()
	var camera: Camera2D = Camera2D.new()
	var room: Vector2 = get_viewport().get_visible_rect().size / Vector2(map.size_cells)
	var fit: float = minf(room.x, room.y) / Units.PER_METRE
	camera.zoom = Vector2.ONE * (params.get("zoom", fit) as float)
	camera.position = middle
	add_child(camera)
	camera.make_current()
	for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected.process_mode = Node.PROCESS_MODE_DISABLED
	for lamp: Node in get_tree().get_nodes_in_group(RoostLight.GROUP):
		var at_lamp: MapMarker = _marker_of(map, lamp as Node2D)
		if at_lamp != null and at_lamp.text("circuit") == params.get("lit", ""):
			(lamp as RoostLight).switch_on()
	# Lamps flicker from a random start, which would make every picture differ.
	for lamp: WorldLight in find_children("*", "WorldLight", true, false):
		lamp.flicker = 0.0
		lamp.energy = lamp.brightness


func _marker_of(map: MapLocation, lamp: Node2D) -> MapMarker:
	for marker: MapMarker in map.markers(&"roost_light"):
		if marker.global_position().is_equal_approx(lamp.global_position):
			return marker
	return null
