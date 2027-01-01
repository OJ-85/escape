class_name HazardFumes
extends Node2D
## Thin smoke above the hot layer. An acid hit draws vapour at the point it bites.

var _clock := 0.0
var _acid := false
var _contact := false
var _smoke := Assets.texture(&"sprite.fx.particle_soft")
var _spark := Assets.texture(&"sprite.fx.particle_spark")
var _colour: Color
var _size: float


func _init(
	kind: HazardPatch.Kind, radius: float, level: Layers.Level, contact: bool = false
) -> void:
	_size = radius
	_contact = contact
	light_mask = Layers.light_bit(level)
	z_index = 18
	_acid = kind == HazardPatch.Kind.ACID
	_colour = Color("cad087") if _acid else Color("4a413d")
	if kind == HazardPatch.Kind.UV:
		_colour = Color("c4a8f2")


func _process(delta: float) -> void:
	_clock += delta
	if _contact and _clock >= 0.48:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var count := 3 if _contact else 8
	for i: int in count:
		var step := i * 2.39
		var share := _clock / 0.48 if _contact else fposmod(_clock * 0.76 + i * 0.37, 1.)
		var from := Vector2.from_angle(step) * _size * (0.1 + 0.047 * i)
		var drift := Vector2(sin(step + share * 5) * 5, -15 - 2 * i) * share
		var at := from + drift
		var size := minf(_size * 0.67, 36.) * (0.31 + share)
		var density := sin(PI * share) * (0.57 if _contact else 0.33)
		draw_set_transform(at, step + share)
		draw_texture_rect(
			_smoke,
			Rect2(-0.5 * Vector2.ONE * size, Vector2.ONE * size),
			false,
			Color(_colour, density)
		)
		if _acid:
			if _contact:
				draw_arc(
					Vector2.ZERO,
					1.0 + share * 2.5,
					0.0,
					TAU,
					8,
					Color(Color("dae567"), density),
					1.25
				)
		elif i % 2 == 0:
			draw_set_transform(from + drift * 1.35, 0.34 * sin(step + share * 4))
			draw_texture_rect(
				_spark, Rect2(-4, -4, 8, 8), false, Color(Color("ffce79"), 0.84 * sin(PI * share))
			)
