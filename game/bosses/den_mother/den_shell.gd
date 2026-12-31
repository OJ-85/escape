class_name DenShell
extends Node2D
## Draw in the torso painting's own 300 by 276 space. The face sockets follow its pivot.

const EGGS: Array[Vector2] = [
	Vector2(-46, -60), Vector2(-82, -26), Vector2(-90, 30), Vector2(-39, 1), Vector2(-67, 72)
]
const BONE := Color("ceb998")
const SEAM := Color("422725")
const WET := Color("f5edce")
const MUSCLE := Color("8c3631")

var phase: int = 0
var light: float = 0.0
var split: float = 0.0
var spent: float = 0.0
var pulse: float = 0.0
var wires: float = 0.0


func _draw() -> void:
	var breath := 1.0 + .045 * sin(pulse * TAU) * (1.0 - spent)
	if phase > 0 or split > 0 or light > 0:
		_wound(breath)
	for i: int in EGGS.size():
		var origin := EGGS[i]
		var part := 1.0 if origin.y > 0 else -1.0
		origin.y += part * (split * 17 + spent * 7)
		origin.x -= split * 12
		draw_set_transform(origin, .36 * i - .7 + spent * part, Vector2.ONE * breath)
		if i < phase * 2:
			_crater(i)
		else:
			_face(i)
	draw_set_transform(Vector2.ZERO)
	if light > 0:
		for i: int in 8:
			var x := 32.0 * sin(i * 3.2 + .6)
			var pos := Vector2(x, -66 - 57 * fposmod(pulse + i * .23, 1.0))
			draw_arc(pos, 9.0, .3, 3.2, 8, Color(WET, light * .69), 3.5, true)
	if wires > 0:
		for i: int in 3:
			var end := Vector2(-29 + 25 * i, -92 - wires * 93)
			var kink := end * .61 + Vector2(34 * sin(i * 4 + pulse * 17), 3)
			draw_polyline(PackedVector2Array([Vector2(7, -18), kink, end]), SEAM, 7, true)
			draw_line(end, end + Vector2(-11, -14), Color("e6ad58"), 4, true)


func _face(i: int) -> void:
	var shell := BONE.lerp(Color("f3dfa9"), light)
	draw_circle(Vector2.ZERO, 17.0, SEAM)
	draw_circle(Vector2(-1, -1), 15.5, shell.darkened(.22))
	draw_circle(Vector2(-3, -1), 13.5, shell)
	for y: int in [-6, 6]:
		var eye := Vector2(0, y)
		draw_circle(eye, 4.9, SEAM)
		draw_circle(eye + Vector2(-1, -1), 2.3, Color("241914"))
	var mouth := Vector2(10, 0)
	draw_line(
		mouth + Vector2.UP * 5,
		mouth + Vector2.DOWN * 5,
		SEAM,
		5 + 2 * sin(pulse * 6 + i) * (1 - spent),
		true
	)
	draw_arc(Vector2(-2, 0), 11, 3.45, 4.61, 8, WET, 2.6, true)
	draw_line(Vector2(-15, 2), Vector2(-20, 7), MUSCLE, 2.0, true)


func _crater(i: int) -> void:
	draw_circle(Vector2.ZERO, 20, SEAM)
	draw_circle(Vector2.ZERO, 16, MUSCLE)
	draw_circle(Vector2(-2, 0), 11, Color("2f191a"))
	draw_arc(Vector2.ZERO, 18, -.4, 1.6, 12, BONE, 4, true)
	var end := Vector2(-32 - split * 25, 16 * sin(i + pulse * 3) * (1 - spent))
	draw_line(Vector2.ZERO, end, MUSCLE, 6, true)
	draw_line(end, end + Vector2(-8, -4), WET, 2, true)


func _wound(breath: float) -> void:
	var spread := 5 * phase + 17 * split + 10 * light
	var colour := MUSCLE.lerp(Color("de7353"), maxf(split, light))
	for side: int in [-1, 1]:
		var edge := PackedVector2Array()
		for j: int in 13:
			var u := j / 12.0
			var arch := sin(PI * u)
			var dy := arch * (spread * breath + 3 * sin(j * side * 4.7))
			edge.append(Vector2(-61 + 124 * u, side * dy))
		draw_polyline(edge, SEAM, spread + 12, true)
		draw_polyline(edge, colour.darkened(.32), spread + 8, true)
		draw_polyline(edge, colour, spread * .52 + 6, true)
		for j: int in range(2, 11, 2):
			var ridge := edge[j] + Vector2(0, side * (spread * .37 + 3))
			var tip := ridge + Vector2(5 + 6 * cos(j), side * (10 + 3 * sin(j)))
			draw_line(ridge, tip, SEAM, 7, true)
			draw_line(ridge, tip, BONE, 4, true)
			draw_line(edge[j - 1], edge[j], Color(WET, .54), 2, true)
	var size := (spread + 2) * breath
	draw_circle(Vector2.ZERO, size, SEAM)
	for i: int in 5:
		var at := Vector2.from_angle(i * 1.26 + .23) * size * .44
		draw_circle(at, size * .43, colour.darkened(.39))
		draw_circle(at - Vector2.ONE, size * .36, colour)
		draw_arc(at, size * .26, 3.55, 5.3, 10, WET, 2, true)
