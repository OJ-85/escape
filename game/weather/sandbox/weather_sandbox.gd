extends Sandbox
## A place of Millrace under a sky that is held. `golden_setup` also takes the "sky" as fog, rain
## and ash, the "zoom", "at" in metres, and how far into a lightning stroke the picture is.

const PLACE: String = "res://content/locations/millrace/%s.tscn"

@export var place: String = "gas_station"
@export var sky: Vector3 = Vector3(0.2, 0.9, 0.0)

var weather: WeatherSystem = WeatherSystem.new()


func _ready() -> void:
	add_child((load(PLACE % place) as PackedScene).instantiate())
	super()
	WorldStreamer.current(get_tree()).load_now(player_position)
	add_child(weather)
	weather.hold(sky.x, sky.y, sky.z)


func golden_setup(params: Dictionary) -> void:
	super(params)
	player.queue_free()
	for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected.queue_free()
	var held: Array = params["sky"]
	weather.hold(held[0] as float, held[1] as float, held[2] as float)
	weather.settle()
	var at: Array = params["at"]
	var camera: Camera2D = Camera2D.new()
	camera.position = Vector2(at[0] as float, at[1] as float) * Units.PER_METRE
	camera.zoom = Vector2.ONE * (params.get("zoom", 1.0) as float)
	add_child(camera)
	camera.make_current()
	WorldStreamer.current(get_tree()).load_now(camera.position)
	# Lamps flicker from a random start, which would make every picture differ.
	for lamp: WorldLight in find_children("*", "WorldLight", true, false):
		lamp.flicker = 0.0
		lamp.energy = lamp.brightness
	if params.has("stroke"):
		var bolt: WeatherLightning = weather.lightning
		bolt.set_process(false)
		bolt.enabled = true
		bolt.rotation = 0.6
		bolt.energy = WeatherLightning.stroke(params["stroke"] as float) * 1.1
