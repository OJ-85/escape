extends Node2D
## Same poses in each column. The third uses joint poses instead of the rendered film.


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for i: int in 70:
		var tile := Assets.sprite(&"tile.world.parking")
		tile.z_index = -50
		tile.position = 128 * Vector2(i % 14, floori(i / 14.))
		add_child(tile)
	var actors := Node2D.new()
	add_child(actors)
	actors.process_mode = Node.PROCESS_MODE_DISABLED
	for i: int in 15:
		var rig := ArtRig.new()
		rig.rig_id = &"rig.player"
		rig.scale *= 5.
		var row := floori(i / 5.)
		rig.position = Vector2(84 + 348 * (i % 5), 102 + row * 208)
		actors.add_child(rig)
		ViralDress.new().show_on(rig, ViralLoad.STATES[i % 5])
		if row == 1:
			rig.hold(&"hand_r", &"sprite.weapons.crowbar")
			rig.play(&"attack_light", 1.)
			rig.advance(.47)
		elif row == 2:
			rig.paired_pose(&"warm_hands", .42)
		else:
			rig.advance(.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/infection.png")
	get_tree().quit()
