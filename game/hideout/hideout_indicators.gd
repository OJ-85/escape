class_name HideoutIndicators
extends Node2D
## Emissive details only. The real lamp, visibility and noise keep their own clocks.

enum Kind { ENGINE, TUBE, STOVE, COIL }

const RESERVE: float = .1

var kind: Kind
var running: bool
var fuel: float
var warmth: float
var arc: float
var age: float


func _init(type: Kind) -> void:
	kind = type
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow


func engine(delta: float, power: HideoutPower, picture: Sprite2D) -> void:
	fuel = clampf(power.fuel_l / power.tank_l(), 0., 1.)
	running = power.is_powered()
	age += delta
	picture.position = (
		Vector2(.58 * sin(89. * age), .42 * sin(109. * age)) if running else Vector2.ZERO
	)
	position = picture.position
	queue_redraw()


func feed(delta: float, on: bool) -> void:
	if not on and not running and warmth == 0. and arc == 0.:
		return
	running = on
	age += delta
	warmth = move_toward(warmth, 1. if on else 0., delta * (1.9 if on else 6.))
	arc = maxf(0., arc - delta)
	queue_redraw()


func _draw() -> void:
	match kind:
		Kind.ENGINE:
			_motor()
		Kind.TUBE:
			for x: float in [-1.75, 1.5]:
				var bottom := Vector2(x, 8.5)
				var top := bottom - Vector2(0, 17. * warmth)
				draw_line(top, bottom, Color(.54, .24, 1., .24 * warmth), 7.)
				draw_line(top, bottom, Color(.8, .65, 1., warmth), 1.95)
		Kind.STOVE:
			if running:
				_flame()
		Kind.COIL:
			if running:
				draw_circle(Vector2(10.75, -3), 1.35, Color("f7c165"))
			if arc > 0.:
				var path := PackedVector2Array()
				for n: int in 8:
					path.append(Vector2(9 * sin(31. * age + n * 2.7), -10 + n * 3))
				draw_polyline(path, Color(.55, .88, 1., arc * 4.), 1.55)


func _motor() -> void:
	var low: bool = fuel <= RESERVE
	var amber := Color("ffb640")
	draw_rect(Rect2(-11, 3, 10, 2.4), Color(.08, .07, .05, .8))
	if fuel > 0:
		draw_rect(Rect2(-11, 3, maxf(1., fuel * 10), 2.4), amber if low else Color("afc783"))
	if not running:
		return
	# A pulsing warning triangle replaces the round pilot light near empty.
	if low:
		var warning := PackedVector2Array([Vector2(-6, -8), Vector2(-2, 0), Vector2(-10, 0)])
		amber.a = .72 + .28 * sin(age * 9.)
		draw_colored_polygon(warning, amber)
		draw_line(Vector2(-6, -5.5), Vector2(-6, -2.5), Color.BLACK, 1.)
		draw_circle(Vector2(-6, -1.3), .52, Color.BLACK)
	else:
		draw_circle(Vector2(-6, -3.5), 1.7, Color("aed78a"))
	for i: int in 5:
		var t := fmod(age + i * .22, 1.1) / 1.1
		var point := Vector2(10. + t * (7. + sin(5. * age + i)), -10.75 - t * 17.)
		draw_circle(point, 1. + 4. * t, Color(.31, .30, .28, .45 * (1. - t)))


func _flame() -> void:
	var at := Vector2(-4.5, -.75)
	draw_circle(at, 10., Color(.94, .38, .06, .22))
	for i: int in 7:
		var point := at + Vector2.from_angle(i * TAU / 7) * 4.3
		var tip := point + Vector2(sin(age * 14. + i), -3. + sin(22. * age + i))
		draw_line(point, tip, Color("e77729"), 2.5)
		draw_circle(point, 1.08, Color("ffd371"))
