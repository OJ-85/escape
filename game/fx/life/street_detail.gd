class_name StreetDetail
extends Node2D
## Draw in the prop's frame, in world pixels. These have no bodies, signals or audio.

enum Kind { NONE, HAZARDS, SIGNAL, SCREEN, COILS, FAN, LINE, FLAG, CROW, RAT }

const AMBER := Color("ffae47")
const INK := Color("1e1917")

var kind: Kind
var home: Vector2
var _phase: float
var _time: float
var _wind: Vector2
var _flash: float
var _escape := Vector2.ZERO
var _flight := 0.0


static func choose(prop: String, roll: int) -> Kind:
	if prop.begins_with("car_sedan") and roll < 3:
		return Kind.HAZARDS
	if prop.begins_with("car_burnt") and roll < 4:
		return Kind.CROW
	var result := Kind.NONE
	match prop:
		"trash_bag":
			result = Kind.RAT if roll < 2 else Kind.NONE
		"fence_wood", "fence_picket":
			result = Kind.LINE if roll < 2 else Kind.NONE
		"fence_chain":
			result = Kind.FLAG if roll == 0 else Kind.NONE
		"barrier":
			result = Kind.SIGNAL if roll < 3 else Kind.NONE
		"air_conditioner":
			result = Kind.FAN
		"television":
			result = Kind.SCREEN if roll < 5 else Kind.NONE
		"vending_machine":
			result = Kind.COILS
	return result


func _init(prop: Sprite2D, effect: Kind) -> void:
	kind = effect
	home = prop.global_position
	_phase = float(hash(home) % 628) / 100.0
	scale = Vector2.ONE / Units.ART_SCALE
	light_mask = prop.light_mask
	if kind in [Kind.HAZARDS, Kind.SIGNAL, Kind.SCREEN, Kind.COILS]:
		var light := CanvasItemMaterial.new()
		light.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = light
	hide()
	prop.add_child(self)


func step(
	delta: float, seconds: float, wind: Vector2, flash: float, viewer: Vector2, flee: float
) -> void:
	if _flight >= 1.0:
		return
	_time = seconds + _phase
	_wind = wind.rotated(-global_rotation)
	_flash = flash
	if kind == Kind.CROW or kind == Kind.RAT:
		if _escape.is_zero_approx() and home.distance_squared_to(viewer) < flee * flee:
			_escape = viewer.direction_to(home)
			if _escape.is_zero_approx():
				_escape = Vector2.UP
		if not _escape.is_zero_approx():
			_flee(delta)
	visible = _flight < 1.0
	queue_redraw()


func _flee(delta: float) -> void:
	var bird := kind == Kind.CROW
	_flight = minf(1.0, _flight + delta / (1.3 if bird else 0.72))
	var along := Units.m(5.0 if bird else 1.9) * _flight
	var side := sin(_flight * 9.0) * (8.0 if bird else 3.0)
	global_position = home + _escape * along + _escape.orthogonal() * side
	if bird:
		global_position.y -= Units.m(2.4) * _flight
		z_index = 25
	modulate.a = 1.0 - smoothstep(0.7, 1.0, _flight)


func _draw() -> void:
	match kind:
		Kind.HAZARDS:
			var pulse := smoothstep(-0.2, 0.6, sin(_time * 4.5))
			for x: float in [-70.0, 68.0]:
				for y: float in [-21.0, 21.0]:
					_bulb(Vector2(x, y), AMBER, pulse)
		Kind.SIGNAL:
			draw_rect(Rect2(-33, -9, 8, 18), INK)
			for i: int in 3:
				var p := Vector2(-29, -5 + i * 5)
				draw_circle(p, 2, Color("433935"))
				if i == 1:
					_bulb(p, AMBER, smoothstep(-0.2, 0.4, sin(_time * 3.2)))
		Kind.SCREEN:
			var beam := fposmod(_time * 8.0, 29.0)
			draw_rect(Rect2(-15, 8, 30, 1.8), Color(0.6, 0.9, 1, 0.45))
			draw_line(Vector2(beam - 15, 9), Vector2(beam - 11, 9), Color("cbe4e5"), 1.3)
			_bulb(Vector2(16, 6), Color("fe5730"), 0.6)
		Kind.COILS:
			var x := 6.0 * sin(_time * 0.95)
			draw_rect(Rect2(-11, 9, 20, 2), INK)
			draw_rect(Rect2(x - 3, 9, 6, 2), Color("a8d7ad"))
			_bulb(Vector2(13, 4), Color("b9e8a4"), 0.5)
		Kind.FAN:
			_fan()
		Kind.LINE, Kind.FLAG:
			_cloth()
		Kind.CROW, Kind.RAT:
			_animal()


func _bulb(p: Vector2, tint: Color, pulse: float) -> void:
	var light := lerpf(0.72, pulse, _flash)
	draw_circle(p, 5, Color(tint, light * 0.24))
	draw_circle(p, 1.9, Color(tint, light))
	draw_circle(p, 0.9, Color(Color.WHITE, light * 0.84))


func _fan() -> void:
	var hub := Vector2(-5.4, 0)
	draw_circle(hub, 9.7, Color("181a1cc4"))
	for i: int in 4:
		var arm := Vector2.from_angle(_time * 4.2 + i * PI * 0.5)
		draw_line(hub + arm * 1.6, hub + arm * 8.6 + arm.orthogonal() * 1.5, Color("92836f"), 3.2)
	for i: int in range(-8, 9, 4):
		var r := sqrt(94.0 - i * i)
		draw_line(hub + Vector2(-r, i), hub + Vector2(r, i), Color("352c28"), 0.8)
	draw_circle(hub, 2.4, Color("837363"))


func _cloth() -> void:
	var flag := kind == Kind.FLAG
	if flag:
		draw_set_transform(Vector2.ZERO, _wind.angle() - PI * 0.5)
	if not flag:
		draw_line(Vector2(-36, 0), Vector2(36, 0), INK, 0.9)
	var dye: Array[Color] = [Color("aa503d"), Color("c9b99b"), Color("687a77")]
	for i: int in 1 if flag else 3:
		var a := Vector2.ZERO if flag else Vector2(-28 + i * 19, 0)
		var b := a + Vector2(6 if flag else 13, 0)
		for j: int in 5:
			var angle := sin(4.0 * _time + i - j * 0.85)
			var drift := Vector2(_wind.x * 1.6, 1.35 + absf(_wind.y) * 1.5)
			if flag:
				drift = Vector2(0, 2.2 + _wind.length() * 1.7)
			var c := a + drift + Vector2(angle * 0.85, 0)
			var d := b + drift + Vector2(angle, 0.32 * cos(_time * 3 + i - j))
			var tint := dye[i].darkened(0.12 + 0.10 * angle)
			draw_colored_polygon(PackedVector2Array([a, b, d, c]), tint)
			a = c
			b = d


func _animal() -> void:
	var bird := kind == Kind.CROW
	var heading := _phase if _flight == 0.0 else _escape.angle() - global_rotation
	var stride := sin(31.0 * _time)
	var size := 1.0 + _flight * 0.55 if bird else 0.75
	draw_set_transform(Vector2.ZERO, heading, Vector2.ONE * size)
	draw_circle(Vector2.ZERO, 4.3, Color("1b14135d"))
	if bird:
		var spread := 0.12 if _flight == 0.0 else 0.72 + 0.28 * stride
		for side: int in [-1, 1]:
			var elbow := Vector2(1.8, side * 7 * spread)
			var tip := Vector2(-3 + stride * 3, side * 13 * spread)
			draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(3, 0),
						elbow,
						tip,
						tip + Vector2(-3, -side * spread),
						Vector2(-4, side * 4 * spread)
					]
				),
				Color("24212a")
			)
			draw_line(elbow, tip, Color("494959"), 1.2)
		draw_line(Vector2(-8, 0), Vector2.ZERO, INK, 3.8)
	else:
		var bend := stride if _flight > 0 else sin(3.0 * _time)
		draw_polyline(
			PackedVector2Array([Vector2(-3, 0), Vector2(-8, bend * 2), Vector2(-14, -bend)]),
			Color("85554a"),
			1.4
		)
		draw_circle(Vector2(-2, bend), 3.9, Color("44312c"))
	var head := Vector2(4, sin(_time * 4.4))
	draw_circle(Vector2.ZERO, 3.4, INK if bird else Color("614436"))
	draw_line(head, head + Vector2(4, 0), INK, 1.7)
	draw_circle(head, 2.4, INK)
	draw_circle(head + Vector2(0, -1), 0.7, Color("ddc6a9"))
