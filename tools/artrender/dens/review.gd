extends Node2D
## Stage the same sprites and motion as the clinic. Sample every twelve ticks at 60 Hz.

var colony: Array[DenTissue] = []


func _prop(at: int, id: StringName, kind: DenTissue.Kind) -> void:
	var sprite := Assets.sprite(id)
	sprite.position = Vector2(100, at)
	add_child(sprite)
	var tissue := DenTissue.attach(sprite, kind, Layers.Level.STREET)
	tissue.spread = .68
	colony.append(tissue)


func _growth(at: int, scene: PackedScene) -> DenGrowth:
	var tuft := scene.instantiate() as DenGrowth
	tuft.position = Vector2(100, at)
	(tuft.get_node("Saveable") as Saveable).save_id = "review.%d" % at
	add_child(tuft)
	return tuft


func _cut(tuft: DenGrowth) -> void:
	DenHeartLook.withdraw(tuft, tuft._sprite, tuft.is_heart)
	tuft._sprite = null
	tuft.load_state({"cut": true})


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color("363334"))
	var light := DirectionalLight2D.new()
	light.height = .6
	light.energy = .45
	add_child(light)
	var heart := _growth(97, preload("res://game/dens/den_heart.tscn"))
	var flower := _growth(244, preload("res://game/dens/den_growth.tscn"))
	flower.scale = Vector2.ONE * 1.76
	colony.append(flower.find_children("*", "DenTissue", true, false)[0] as DenTissue)
	_prop(350, &"sprite.world.den_threads", DenTissue.Kind.THREAD)
	_prop(458, &"sprite.world.den_wall_growth", DenTissue.Kind.WALL)
	_prop(538, &"sprite.world.den_cocoon", DenTissue.Kind.COCOON)
	_prop(612, &"sprite.dens.plug", DenTissue.Kind.PLUG)
	var sheet := Image.create_empty(200 * 20, 650, false, Image.FORMAT_RGB8)
	for n: int in 229:
		if n == 94:
			var step := NoiseEvent.new()
			step.id = &"noise.sprint"
			step.position = Vector2(100, 350)
			Events.senses.noise_emitted.emit(step)
		if n == 109 or n == 151:
			for tissue: DenTissue in colony:
				tissue._light = 1. if n == 109 else 0.
		if n == 119:
			heart._look.bleed(Vector2.RIGHT)
		if n == 190:
			_cut(heart)
			_cut(flower)
		await RenderingServer.frame_post_draw
		if n % 12 == 0:
			var image := get_viewport().get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(image, Rect2i(0, 0, 200, 650), Vector2i(roundi(n * 200. / 12.), 0))
		await get_tree().process_frame
	sheet.save_png("res://build/den_motion.png")
	get_tree().quit()
