class_name ArtMotion
extends Node2D
## Sample the rig itself. A clip is isolated from random wardrobe phase, gait mixing
## and the game clock so a frame number always means the same pose.

var rig: ArtRig
var lamp: PointLight2D
var clip: StringName = &"walk"
var speed: float = 1.0
var _time: float = 0.0
var _size: float = 4.0


func _ready() -> void:
	var name_id := "player"
	var output := ""
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--rig":
				name_id = value
			"--clip":
				clip = StringName(value)
			"--speed":
				speed = value.to_float()
			"--motion-out":
				output = arg.trim_prefix("--motion-out=")
	var id := StringName("rig." + name_id)
	var definition := Content.registry(&"rigs").get_def(id) as ArtRigDef
	if definition == null or not definition.clips.has(clip):
		push_error("No such rig and clip: %s %s" % [id, clip])
		get_tree().quit(1)
		return
	if output != "":
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		get_viewport().transparent_bg = true
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.69, 0.69, 0.69)
	add_child(ambient)
	rig = ArtRig.new()
	rig.rig_id = id
	add_child(rig)
	rig.set_process(false)
	rig._shadow.visible = false
	lamp = PointLight2D.new()
	lamp.texture = Assets.texture(&"sprite.fx.light_round")
	lamp.texture_scale = 950.0 / lamp.texture.get_width()
	lamp.height = 120
	lamp.energy = 1.25
	add_child(lamp)
	rig.position = get_viewport_rect().size / 2
	if output != "":
		set_process(false)
		_capture(output)


func _seconds(key: StringName) -> float:
	var timing: ArtRigAnimation = rig.def.clips[key]
	if timing.stride > 0 and not rig.def.baked.has(key):
		for gait: Dictionary in rig.def.gaits:
			if StringName(gait["animation"] as String) == key and (gait["speed_mps"] as float) > 0:
				return Units.to_metres(timing.stride) / (gait["speed_mps"] as float)
	return timing.seconds


func _process(delta: float) -> void:
	_time += delta * speed
	_show(clip, fposmod(_time / _seconds(clip), 1.0))


func _show(key: StringName, phase: float) -> void:
	rig.scale = Vector2.ONE * _size
	lamp.position = rig.position + Vector2.from_angle(phase * TAU) * 146.0
	if rig.def.baked.has(key):
		rig._film.display(key, phase, key, phase, 0.0, Vector2.ZERO, 1.0)
	else:
		if rig._film != null:
			rig._film.puppet()
		rig._pose.fill(Vector3.ZERO)
		rig.def.clips[key].add_to(rig._pose, phase, 1.0)
		rig._apply_pose()


func _joints() -> Dictionary:
	var result := {}
	for key: StringName in rig.def.targets:
		if key == ArtRigDef.BODY:
			continue
		var node := rig.socket(key)
		var at := rig.to_local(node.global_position) / Units.PER_METRE
		result[String(key).replace("leg_", "foot_")] = [at.x, at.y]
	return result


func _capture(folder: String) -> void:
	var report := {}
	var radius := 0.1
	var selected: Array = []
	for key: StringName in rig.def.clips:
		var timing: ArtRigAnimation = rig.def.clips[key]
		var baked: Dictionary = rig.def.baked.get(key, {})
		var looping := timing.loops()
		var poses: Array = []
		if not baked.is_empty():
			poses = baked["sockets"]
			looping = baked["mode"] in ["loop", "gait"]
		else:
			for i: int in ArtRigAnimation.SAMPLES + (0 if looping else 1):
				_show(key, float(i) / ArtRigAnimation.SAMPLES)
				poses.append(_joints())
		report[key] = {
			"poses": poses,
			"seconds": _seconds(key),
			"loop": looping,
			"stride": Units.to_metres(timing.stride),
			"strike": timing.strike,
			"fps": baked.get("fps", 0)
		}
		if key == clip:
			selected = poses
			for pose: Dictionary in poses:
				for point: Array in pose.values():
					radius = maxf(radius, maxf(absf(point[0] as float), absf(point[1] as float)))
	_size = minf(4.0, rig.position.x / Units.m(radius + 0.35))
	var file := FileAccess.open(folder.path_join("samples.json"), FileAccess.WRITE)
	file.store_string(
		JSON.stringify({"clips": report, "pixels_per_metre": _size * Units.PER_METRE})
	)
	file.close()
	var intervals := selected.size() if report[clip]["loop"] else selected.size() - 1
	for i: int in selected.size():
		_show(clip, float(i) / maxi(1, intervals))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image.save_png(folder.path_join("%04d.png" % i)) != OK:
			get_tree().quit(1)
			return
	print("Motion captured ", selected.size())
	get_tree().quit()
