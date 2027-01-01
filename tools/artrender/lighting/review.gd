extends Node2D


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	GameClock.running = false
	GameClock.set_time(1, 1.)
	for i: int in 45:
		var tile := Assets.sprite(&"tile.world.parking")
		tile.z_index = -50
		tile.position = 128 * Vector2(i % 9, floori(i / 9.))
		add_child(tile)
	var world := WorldRoot.new()
	add_child(world)
	var sky := WeatherSystem.new()
	world.add_child(sky)
	sky.hold(.36, 0.)
	sky.settle()
	for i: int in 4:
		var lamp := WorldLight.new()
		lamp.fixture = StringName("sprite.fx.light_" + ["window", "slats", "cage", "round"][i])
		lamp.color = Color.html(["bed4f5", "e1b990", "ffe9b0", "e4e6cc"][i])
		lamp.radius_m = 4.2
		lamp.position = Vector2(144 + i * 288, 140)
		lamp.brightness = 1.34
		world.add_child(lamp)
	var truck := Assets.sprite(&"sprite.world.ambulance")
	truck.position = Vector2(739, 418)
	truck.rotation_degrees = -8.
	world.add_child(truck)
	RescueLights.fit(truck, Layers.Level.STREET)
	GroundShade.track(world)
	var actor := ArtRig.new()
	actor.rig_id = &"rig.player"
	actor.position = Vector2(114, 409)
	world.add_child(actor)
	var holder := Node2D.new()
	holder.add_to_group(Groups.ENTITY)
	holder.add_child(LevelBody.new())
	world.spawn(holder, actor.position, Layers.Level.STREET)
	var beam := TorchLight.new()
	holder.add_child(beam)
	beam.lend()
	var wall := preload("res://game/core/sandbox/wall.tscn").instantiate() as SandboxWall
	wall.size = Vector2(22, 39)
	world.spawn(wall, Vector2(299, 457), Layers.Level.STREET)
	var barrel := Assets.sprite(&"sprite.world.barrel")
	barrel.position = Vector2(320, 371)
	world.add_child(barrel)
	var target := ArtRig.new()
	target.rig_id = &"rig.husk"
	target.position = Vector2(350, 410)
	target.rotation = PI
	world.add_child(target)
	for i: int in 72:
		await RenderingServer.frame_post_draw
		if i in [19, 60]:
			get_viewport().get_texture().get_image().save_png("res://build/lamps44_%d.png" % i)
	get_tree().quit()
