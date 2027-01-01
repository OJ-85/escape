extends Node2D
## Run at 180x1080 with --fixed-fps 60. Each column advances three ticks.

var boxes: Array[MapContainer] = []
var links: Array[MapLink] = []


func _make(type: String, kind: String, row: int) -> MapThing:
	var scene: PackedScene = load("res://game/world/things/map_%s.tscn" % type)
	var node := scene.instantiate() as MapThing
	var marker := MapMarker.new()
	marker.props = {"kind": kind, "to": "roof"}
	node.map_setup(marker)
	if node.has_node("Saveable"):
		(node.get_node("Saveable") as Saveable).save_id = StringName("workshop." + kind)
	node.position = Vector2(90, 57 + 135 * row)
	node.scale = Vector2.ONE * 2.35
	add_child(node)
	return node


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color("49463d"))
	var light := DirectionalLight2D.new()
	light.height = .74
	light.energy = .4
	add_child(light)
	for k: String in ["crate", "shelf", "locker", "fridge", "safe", "trash"]:
		boxes.append(_make("container", k, boxes.size()) as MapContainer)
	for k: String in ["hatch", "ladder"]:
		links.append(_make("link", k, 6 + links.size()) as MapLink)
	var strip := Image.create_empty(180 * 13, 1080, false, Image.FORMAT_RGB8)
	for frame: int in 37:
		if frame in [0, 1, 4, 28]:
			for box: MapContainer in boxes:
				box._look.pose(box, frame == 0, frame < 4, frame == 28, true)
		for link: MapLink in links:
			if frame < 19:
				link.climb(frame / 18.)
			elif frame == 19:
				link.release_climb()
		await RenderingServer.frame_post_draw
		if frame % 3 == 0:
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			strip.blit_rect(shot, Rect2i(0, 0, 180, 1080), Vector2i(frame * 60, 0))
		await get_tree().process_frame
	strip.save_png("res://build/storage.png")
	get_tree().quit()
