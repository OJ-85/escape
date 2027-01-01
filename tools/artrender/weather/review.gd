extends Node2D


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for i: int in 16:
		var tile := Assets.sprite(&"tile.world.parking")
		tile.z_index = -50
		tile.position = 128 * Vector2(i % 8, i >> 3)
		add_child(tile)
	var actors := Node2D.new()
	add_child(actors)
	for i: int in 5:
		var actor := ArtRig.new()
		actor.rig_id = &"rig.player" if i == 0 else &"rig.husk"
		actor.position = Vector2(90 + i * 192, 108)
		actor.rotation = 0. if i == 0 else PI
		actors.add_child(actor)
	var ground := WeatherLayer.create(WeatherLayer.GROUND)
	var air := WeatherLayer.create(WeatherLayer.AIR)
	var cover := WeatherCover.new()
	cover.follow(get_tree(), Vector2(480, 108), Layers.Level.STREET)
	add_child(ground)
	add_child(air)
	for j: int in 4:
		await get_tree().process_frame
	actors.process_mode = Node.PROCESS_MODE_DISABLED
	var skies := [
		Vector3.ZERO, Vector3(.85, 0, 0), Vector3(.1, 0, .9), Vector3(.1, .75, 0), Vector3(.2, 1, 0)
	]
	var out := "weather"
	for i: int in skies.size():
		var sky: Vector3 = skies[i]
		var values: Dictionary[StringName,Variant] = {
			&"cover": cover.texture,
			&"cover_corner": cover.corner_m,
			&"seconds": 7.6,
			&"fog": sky.x,
			&"rain": sky.y,
			&"ash": sky.z,
			&"ash_cover": sky.z * .48,
			&"wetness": minf(1., sky.y * 2),
			&"storm": 1. if i == 4 else 0.
		}
		for layer: WeatherLayer in [ground, air]:
			layer.show_over(get_viewport_rect(), Layers.Level.STREET, values)
		for seen: bool in [true, false]:
			actors.visible = seen
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(
				"res://build/%s_%d_%d.png" % [out, i, int(seen)]
			)
			await get_tree().process_frame
	get_tree().quit()
