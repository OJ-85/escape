extends Node2D
## Run at 180x840 with --fixed-fps 60. Each column advances four ticks.


func _thing(type: String, row: int, props: Dictionary = {}) -> MapThing:
	var scene: PackedScene = load("res://game/world/things/map_%s.tscn" % type)
	var thing: MapThing = scene.instantiate() as MapThing
	var marker: MapMarker = MapMarker.new()
	marker.props = props
	marker.type = StringName(type)
	thing.map_setup(marker)
	(thing.get_node("Saveable") as Saveable).save_id = StringName("workshop.%d" % row)
	thing.position = Vector2(90, (83 if row == 0 else 70) + 140 * row)
	thing.scale = Vector2.ONE * 2.1
	add_child(thing)
	return thing


func _strike(target: MapThing, amount: float, direction: Vector2) -> void:
	var hit: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT)
	hit.direction = direction
	HealthComponent.of(target).apply_damage(hit)


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color("49463d"))
	var light := DirectionalLight2D.new()
	light.height = 0.63
	light.energy = 0.47
	add_child(light)
	var door := _thing("door", 0, {"lock": "simple"}) as MapDoor
	var wood := _thing("door", 1) as MapDoor
	var steel := _thing("door", 2, {"key": "item.shop_key", "axis": "y"}) as MapDoor
	var window := _thing("window", 3) as MapWindow
	var boards := BoardsLook.new()
	var panel := Node2D.new()
	panel.position = Vector2(90, 630)
	panel.scale = Vector2.ONE * 2.1
	add_child(panel)
	var other := _thing("door", 5) as MapDoor
	var strip := Image.create_empty(180 * 14, 840, false, Image.FORMAT_RGB8)
	for frame: int in 53:
		if frame == 1:
			door.unlock()
			door.open()
			boards.pose(panel, true, 1.)
		if frame == 25:
			door.close()
			window.smash()
			_strike(other, 120., Vector2.UP)
			boards.pose(panel, true, .65)
		if frame in [1, 9, 17, 25]:
			_strike(wood, 30., Vector2.DOWN)
			_strike(steel, 30., Vector2.LEFT)
		if frame == 32:
			boards.pose(panel, true, .32)
		if frame == 37:
			boards.pose(panel, false, 0.)
		await RenderingServer.frame_post_draw
		if frame % 4 == 0:
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			strip.blit_rect(shot, Rect2i(0, 0, 180, 840), Vector2i(45 * frame, 0))
		await get_tree().process_frame
	strip.save_png("res://build/thresholds.png")
	get_tree().quit()
