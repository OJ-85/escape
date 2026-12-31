extends ArtStyleTest
## The same clock, light and blocking on both checkouts. Positions are metres.
const FPS := 24
const ROUTES := [
	[
		[0, -14, 3.35],
		[1, -14, 3.35],
		[7, -4, 3.35],
		[9, -4, 3.35],
		[9.4, -4.42, 3.38],
		[10.3, -4, 3.35],
		[11, -4, 3.35],
		[14.5, 3, 4.35],
		[15.9, 3, 4.35],
		[16.4, 2.38, 4.98],
		[17.55, 3.08, 4.32],
		[19.1, 3.08, 4.32],
		[20.35, 8.85, 4.74],
		[21, 9.95, 4.95],
		[22.7, 9.95, 4.95],
		[23.25, 9.57, 4.62],
		[24.35, 10.18, 5.05],
		[25.4, 10.18, 5.05],
		[29, 15.25, 3.2]
	],
	[
		[0, 1.8, 4.88],
		[3.6, 1.8, 4.88],
		[8, -2.92, 3.55],
		[8.95, -2.92, 3.55],
		[9.45, -2.53, 3.6],
		[10.3, -2.9, 3.55]
	],
	[
		[0, 10.6, 1.75],
		[11.65, 10.6, 1.75],
		[15.3, 3.8, 3.98],
		[16.3, 3.8, 3.98],
		[17.6, 4.14, 3.97],
		[17.96, 4.42, 3.82]
	],
	[
		[0, 16.9, 7.36],
		[18.2, 16.9, 7.36],
		[22, 10.82, 5.62],
		[22.85, 10.82, 5.62],
		[23.31, 11.38, 5.94],
		[24.52, 11.04, 5.77]
	]
]
const EVENTS := [
	[7.94, 1, "attack"],
	[8.32, 0, "stagger"],
	[8.83, 0, "attack_light"],
	[9.04, 1, "stagger"],
	[10.23, 0, "attack_light"],
	[10.44, 1, "dead"],
	[15.33, 2, "attack"],
	[15.70, 0, "stagger"],
	[17.45, 0, "attack_light"],
	[17.66, 2, "stagger"],
	[18.34, 0, "attack_light"],
	[18.55, 2, "dead_back"],
	[21.87, 3, "attack"],
	[22.23, 0, "stagger"],
	[22.79, 0, "attack_light"],
	[23.0, 3, "stagger"],
	[24.35, 0, "attack_light"],
	[24.56, 3, "dead"]
]

var cast: Array[ArtRig] = []
var beam: PointLight2D
var cursor := 0
var stains: Array[Sprite2D] = []


func _ready() -> void:
	var start := Time.get_ticks_usec()
	var args := OS.get_cmdline_user_args()
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	add_child(_ambient)
	add_child(_lights)
	if args.has("sheets"):
		await _sheets(args.has("half"))
		get_tree().quit()
		return
	if args.has("items"):
		await _items()
		get_tree().quit()
		return
	if args.has("bench"):
		await _bench()
		get_tree().quit()
		return
	GameClock.running = false
	GameClock.set_time(1, 19.5)
	add_child(PostStack.new())
	_ambient.color = Color(.43, .43, .54)
	_street()
	_company()
	_add_light(&"sprite.fx.light_cone", Vector2.ZERO, 22, Color(1, .94, .79), 1.28)
	beam = _lights.get_child(-1) as PointLight2D
	_sample(0)
	await RenderingServer.frame_post_draw
	print(
		"STREET first_frame_us=", Time.get_ticks_usec() - start, " texture_bytes=", _texture_bytes()
	)
	var movie: FileAccess
	if args.has("record"):
		movie = FileAccess.open("res://build/proof.rgb", FileAccess.WRITE)
	for tick: int in 30 * FPS:
		_sample(float(tick) / FPS)
		await RenderingServer.frame_post_draw
		if movie or (args.has("stills") and tick % FPS == 0):
			var image := get_viewport().get_texture().get_image()
			if movie:
				image.convert(Image.FORMAT_RGB8)
				movie.store_buffer(image.get_data())
			else:
				image.save_png("res://build/at%02d.png" % floori(float(tick) / FPS))
	if movie:
		movie.close()
	print("STREET end texture_bytes=", _texture_bytes())
	get_tree().quit()


func _street() -> void:
	for area: Array in [
		["grass", -36, -12, 72, 36], ["concrete", -36, 0, 72, 11], ["asphalt", -36, 2, 72, 7]
	]:
		_add_ground(["tile.millrace." + str(area[0]), area[1], area[2], area[3], area[4]])
	for mark: Array in MARKS:
		_add(StringName(mark[0] as String), _m(mark[1], mark[2]), mark[3], FLAT)
	for x: int in [-25, -21, -17, 19, 23, 27]:
		_add(&"sprite.world.road_line", _m(x, 5.8), 0, FLAT)
	for x: int in [-19, -15, -11, -7, -3, 1, 13, 17, 21, 25]:
		_add(&"sprite.world.fence_wood", _m(x, -.25), 0, STANDING)
	for x: int in [-19, -11, -5, 2, 11, 18, 24]:
		_add(&"sprite.world.tree_pine", _m(x, -2.23), x * 19, OVERHEAD)
		_add(&"sprite.world.leaves", _m(x, .1), x * 45, FLAT)
		_add(&"sprite.world.bush", _m(x - 1.6, -.78), x * 61, STANDING)
		_add(&"sprite.world.drain", _m(x, 8.77), 0, FLAT)
	for x: int in [-11, 1, 14]:
		_add(&"sprite.world.lamp_post", _m(x, 1.53), 80, OVERHEAD)
		_add_light(&"sprite.fx.light_round", _m(x + .24, 2.84), 11, Color(1, .73, .43), .91)
	for x: int in [-14, 6, 16]:
		_add(&"sprite.world.mailbox", _m(x, .72), 90, STANDING)
	for x: int in [-3, 8, 19]:
		_add(&"sprite.world.dumpster", _m(x, .72), 0, STANDING)
		_add_occluder(_m(x, .72), _m(1.86, 1), 0)
		_add(&"sprite.world.trash_bag", _m(x - 1.22, 1.11), 35, STANDING)
		_add(&"sprite.world.trash_bag", _m(x - 1.48, .61), 155, STANDING)
	for x: int in [-16, 0, 8, 17, 23]:
		_add(&"sprite.world.tree_pine", _m(x, 11.52), x * 7, OVERHEAD)
		_add(&"sprite.world.papers", _m(x + 1.6, 8.96), x * 37, FLAT)
	for spot: Vector3 in [Vector3(-7, 6, -17), Vector3(5, 7.9, 174), Vector3(18, 6.8, 25)]:
		_add(&"sprite.world.car_sedan", _m(spot.x, spot.y), spot.z, STANDING)
		_add_occluder(_m(spot.x, spot.y), _m(4.25, 1.65), deg_to_rad(spot.z))


func _actor(index: int, at: Vector2) -> ArtRig:
	var actor := ArtRig.new()
	actor.rig_id = &"rig.player" if index == 0 else &"rig.husk"
	actor.position = at
	add_child(actor)
	actor.set_process(false)
	if index == 2 and actor._film:
		actor._film.dress({"body": "coat"})
	return actor


func _company() -> void:
	for i: int in ROUTES.size():
		var actor := _actor(i, _position_at(i, 0))
		cast.append(actor)
		actor.rotation = 0.0 if i == 0 else PI
		actor.advance(.11 * i)
	_player = cast[0]
	_player.hold(&"hand_r", &"sprite.weapons.pipe")
	_player.hold(&"hand_l", &"sprite.weapons.torch")


func _position_at(index: int, t: float) -> Vector2:
	var line: Array = ROUTES[index]
	var last: Array = line[0]
	for k: int in range(1, line.size()):
		var pt: Array = line[k]
		if t <= pt[0]:
			return _m(last[1], last[2]).lerp(_m(pt[1], pt[2]), inverse_lerp(last[0], pt[0], t))
		last = pt
	return _m(last[1], last[2])


func _sample(t: float) -> void:
	while cursor < EVENTS.size() and t >= EVENTS[cursor][0]:
		var event: Array = EVENTS[cursor]
		var who: ArtRig = cast[event[1]]
		var action := StringName(event[2] as String)
		if action == &"dead_back" and not who.has_animation(action):
			action = &"dead"
		if action == &"attack":
			who.swing(action, .36, .44)
		elif action == &"attack_light":
			who.swing(action, .21, .24)
		else:
			who.play(action, .9 if action.begins_with("dead") else .5)
		if action.begins_with("dead"):
			who.z_index = -1
			var pool := _add(&"sprite.fx.blood_pool", who.position, event[0] * 15, FLAT)
			pool.scale *= .05
			stains.append(pool)
		cursor += 1
	for pool: Sprite2D in stains:
		pool.scale = pool.scale.move_toward(Vector2.ONE * Units.ART_SCALE, .006)
	var target := 1 if t < 11 else (2 if t < 19 else 3)
	for i: int in cast.size():
		var actor := cast[i]
		var next := _position_at(i, t)
		actor.velocity = (next - actor.position) * FPS
		actor.position = next
		var moving := actor.velocity.length() > 0.01
		if i == 0:
			var face := (cast[target].position - next).angle() if t < 25 else -.3
			actor.rotation = lerp_angle(actor.rotation, face, .18)
			actor.set_stance(&"aim" if not moving and t < 25 else &"")
			actor.set_only_gait(&"run" if actor.velocity.length() > Units.m(4) else &"")
		elif actor.z_index == 0:
			actor.rotation = (_player.position - next).angle()
			var chasing := actor.velocity.length() > Units.m(1.45)
			var gait: StringName = &"walk" if moving else &""
			# The puppet's chase is a stance played above its run.
			if actor.def.clips[&"chase"].stride > 0:
				actor.set_only_gait(&"chase" if chasing else gait)
			else:
				actor.set_only_gait(&"run" if chasing else gait)
				actor.set_stance(&"chase" if chasing else &"")
		actor.advance(1.0 / FPS)
	beam.position = _player.position + Vector2(12, -6).rotated(_player.rotation)
	beam.rotation = _player.rotation
	var close := maxf(_window(t, 5, 11), maxf(_window(t, 13, 19), _window(t, 20, 25)))
	_camera.zoom = Vector2.ONE * (1.84 + close * 1.72)
	_camera.position = _player.position + _m(2.06 - close * 1.46, .22)
	_camera.force_update_scroll()


func _window(t: float, begin: float, end: float) -> float:
	return smoothstep(begin, begin + 1.6, t) * (1 - smoothstep(end - 0.8, end + 1, t))


func _texture_bytes() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)


func _bench() -> void:
	_camera.enabled = false
	var actors: Array[ArtRig] = []
	for i: int in 150:
		var actor := _actor(i % 4, Vector2(32 + i % 15 * 64, 27 + floori(i / 15.0) * 54))
		actor.velocity = Vector2(Units.m(1.3), 0)
		actor.advance(i * .003)
		actors.append(actor)
	var wall: Array[int] = []
	for tick: int in 220:
		var start := Time.get_ticks_usec()
		for actor: ArtRig in actors:
			actor.advance(1.0 / 60)
		await get_tree().process_frame
		if tick >= 40:
			wall.append(Time.get_ticks_usec() - start)
	wall.sort()
	print("CROWD frame_us=", wall[90], " p95_us=", wall[170], " texture_bytes=", _texture_bytes())


func _sheets(half: bool) -> void:
	var loaded: Array[Texture2D] = []
	await RenderingServer.frame_post_draw
	var baseline := _texture_bytes()
	var at := Time.get_ticks_usec()
	for i: int in 3:
		var rig := &"rig.player" if i == 0 else &"rig.husk"
		var definition := Content.registry(&"rigs").get_def(rig) as ArtRigDef
		for key: StringName in definition.baked:
			for part: String in ["head", "body", "legs"]:
				if i != 2 or part == "body":
					var id := definition.sheet_id(key, part, "coat" if i == 2 else "", half)
					loaded.append(Assets.texture(id))
	await RenderingServer.frame_post_draw
	print(
		"ALL texture_bytes=",
		_texture_bytes() - baseline,
		" load_us=",
		Time.get_ticks_usec() - at,
		" atlases=",
		loaded.size()
	)


func _items() -> void:
	_camera.enabled = false
	RenderingServer.set_default_clear_color(Color("#202627"))
	var names := ["canned_food", "water_bottle", "bandage", "battery", "fire_axe", "claw_hammer"]
	for i: int in names.size():
		var icon := _add(
			StringName("icon.items." + str(names[i])),
			Vector2(157 + i % 3 * 204, 225 + floori(i / 3.0) * 211),
			0,
			0
		)
		icon.scale = Vector2.ONE
	var id := &"sprite.portraits.act1_calloway"
	if Assets.has(id):
		var face := _add(id, Vector2(948, 360), 0, 0)
		face.scale = Vector2.ONE * .85
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/items.png")
