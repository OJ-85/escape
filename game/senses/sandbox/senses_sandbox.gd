class_name SensesSandbox
extends Sandbox
## Sandbox that can frame a golden screenshot with `zoom` and `facing_degrees`.


func _ready() -> void:
	super()
	# Only the far sides of a wall cast its shadow, so that light falls on the wall itself.
	for occluder: Node in find_children("*", "LightOccluder2D", true, false):
		(occluder as LightOccluder2D).occluder.cull_mode = OccluderPolygon2D.CULL_COUNTER_CLOCKWISE


func golden_setup(params: Dictionary) -> void:
	var zoom: float = params.get("zoom", 2.0)
	# A camera of its own, because the player's moves with the aim.
	var camera: Camera2D = Camera2D.new()
	camera.zoom = Vector2(zoom, zoom)
	add_child(camera)
	camera.make_current()
	player.rotation = deg_to_rad(params.get("facing_degrees", 0.0) as float)
	super(params)
