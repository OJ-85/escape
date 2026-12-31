extends Node2D
## Run in the disposable worker checkout. Compare at the same fixed clock and resolution.

const PUPPET: StringName = &"rig.player"
const WORKER: StringName = &"rig.worker"


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if not Content.registry(&"rigs").has(WORKER):
		push_error("Bake tests/scenario/art/render_worker.py in a disposable checkout first")
		get_tree().quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "bench":
		await _bench(PUPPET if args[1] == "old" else WORKER)
	else:
		await _review()
	get_tree().quit()


func _make(id: StringName, parent: Node, at: Vector2) -> ArtRig:
	var rig := ArtRig.new()
	rig.rig_id = id
	rig.position = at
	parent.add_child(rig)
	rig.set_process(false)
	return rig


func _bench(id: StringName) -> void:
	var actors: Array[ArtRig] = []
	for i: int in 150:
		var actor := _make(id, self, Vector2(32 + i % 15 * 64, 27 + floori(i / 15.0) * 54))
		actor.velocity = Vector2(Units.m(2.5), 0)
		actor.advance(i * 0.003)
		actors.append(actor)
	var cpu: Array[int] = []
	var wall: Array[int] = []
	for frame: int in 220:
		var start := Time.get_ticks_usec()
		for actor: ArtRig in actors:
			actor.advance(1.0 / 60)
		var elapsed := Time.get_ticks_usec() - start
		await get_tree().process_frame
		if frame >= 40:
			cpu.append(elapsed)
			wall.append(Time.get_ticks_usec() - start)
	cpu.sort()
	wall.sort()
	print("CROWD ", id, " cpu_us=", cpu[90], " frame_us=", wall[90], " p95_us=", wall[170])


func _review() -> void:
	var room := (load("res://game/art/sandbox/rigs.tscn") as PackedScene).instantiate() as Sandbox
	room.show_hud = false
	add_child(room)
	var strip := CanvasLayer.new()
	room.add_child(strip)
	var ground := ColorRect.new()
	ground.color = Color("#40403c")
	ground.size = Vector2(1440, 1120)
	strip.add_child(ground)
	for row: int in 4:
		for i: int in 8:
			for j: int in 2:
				var actor := _make(
					PUPPET if j == 0 else WORKER,
					strip,
					Vector2(73 + i * 180, 70 + 280 * row + j * 140)
				)
				actor.scale = Vector2.ONE * (2.2 if row == 3 else 3.0)
				if row == 0:
					actor.velocity = Vector2(Units.m(2.5), 0)
				if row == 1:
					actor.set_stance(&"aim")
				for step: int in 45:
					actor.advance(1.0 / 60)
				if row == 2:
					actor.swing(&"attack_light", 0.207, 0.243)
				if row == 3:
					actor.play(&"dead", 1.0)
				actor.advance([0.6 * i / 8, 0.2 * i, 0.45 * i / 7, i / 7.0][row])
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/frame_review.png")
