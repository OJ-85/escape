class_name ImpactFrames
extends Node2D
## Eight exposures. Keep the centre at the point of contact as the fragments break away.

const RATE := 24.0
const LAND := 4.0 / RATE
const REACH := [0.09, 0.31, 0.56, 0.83, 1.0, 1.08, 1.13, 1.15]
const THICK := [1.25, 1.1, 1.0, 0.92, 0.76, 0.58, 0.42, 0.18]
const DYES := {
	&"flesh": Color("bd3930"),
	&"bone": Color("e1d2b6"),
	&"wood": Color("d89b55"),
	&"metal": Color("ffb64f"),
	&"stone": Color("c2baaa"),
	&"glass": Color("9dd5d9"),
	&"earth": Color("987150"),
	&"water": Color("8ab6bc"),
	&"block": Color("f9b960"),
	&"parry": Color("a7dbfd"),
	&"stagger": Color("e3b57f")
}

var kind: StringName
var frame := 0
var _seconds := 0.0
var _landing: float
var _tint: Color
var _chip := Assets.texture(&"sprite.fx.particle_chip")
var _drop := Assets.texture(&"sprite.fx.particle_drop")
var _spark := Assets.texture(&"sprite.fx.particle_spark")
var _soft := Assets.texture(&"sprite.fx.particle_soft")


func _init(surface: StringName, direction: Vector2, level: Layers.Level) -> void:
	kind = surface
	_tint = DYES[kind]
	if kind in [&"flesh", &"bone"]:
		var hit := Content.registry(&"effects").get_def(&"fx.combat.hit") as ArtEffectDef
		_landing = Units.m(hit.decal.get("offset_m", 0.0) as float)
	rotation = direction.angle()
	light_mask = Layers.light_bit(level)
	z_index = ArtEffects.PARTICLE_Z
	if kind in [&"metal", &"parry", &"block", &"glass"]:
		_tint = _tint.darkened(0.38 * (1.0 - AccessFlash.amount()))


func _process(delta: float) -> void:
	_seconds += delta
	var next := floori(_seconds * RATE)
	if next >= REACH.size():
		queue_free()
	elif next != frame:
		frame = next
		queue_redraw()


func _draw() -> void:
	var r := REACH[frame] as float
	var w := THICK[frame] as float
	match kind:
		&"block":
			# One curved guard, concave toward the defender.
			draw_arc(Vector2(9, 0), 10 + 5 * r, PI - 1.0, PI + 1.0, 16, _tint, 3 * w, true)
			_spray(_spark, 5, 0.46, 12, PI, r, w)
		&"parry":
			for i: int in 4:
				var turn := i * PI * 0.5 + PI * 0.25
				_dab(
					_spark,
					Vector2.from_angle(turn) * (4 + r * 11),
					turn,
					Vector2(9 * w, 16 * w + 6),
					_tint
				)
		&"stagger":
			for i: int in 3:
				var start := i * TAU / 3.0 + r * 1.6
				draw_arc(Vector2.ZERO, 14 + 5 * r, start, start + 1.35, 12, _tint, 2.4 * w, true)
		&"flesh", &"bone":
			_blood(r, w)
			if kind == &"bone":
				_spray(_chip, 5, 1.35, 20, 0, r, w)
		&"wood":
			_spray(_chip, 7, 0.67, 25, 0, r, w)
		&"metal":
			_spray(_spark, 9, 1.47, 32, 0, r, w)
		&"glass":
			_spray(_chip, 9, 2.85, 24, 0, r, w)
			_spray(_spark, 4, 1.4, 19, 0, r, w)
		&"stone", &"earth":
			_dab(_soft, Vector2(6 * r, 0), 0, Vector2.ONE * (12 + 16 * r), Color(_tint, 0.5 * w))
			_spray(_chip, 7, 2.3 if kind == &"earth" else 1.15, 16, 0, r, w)
		&"water":
			draw_arc(Vector2.ZERO, 4 + 19 * r, 0, TAU, 32, Color(_tint, 0.68), 2 * w, true)
			_spray(_drop, 8, 2.76, 20, 0, r, w)


func _blood(r: float, w: float) -> void:
	var blood: Color = DYES[&"flesh"]
	# The foremost bead meets the decal at its configured offset on frame four.
	if frame < 5:
		var bead := Vector2(_landing * r, -6 * sin(PI * r))
		_dab(_drop, bead, 0, Vector2(12 * w, 17 * w), blood)
	for i: int in 6:
		var angle := -0.56 + 0.21 * i
		var point := Vector2.from_angle(angle) * r * (13 + (i * 7) % 17)
		_dab(_drop, point, angle, Vector2(6 * w, 13 * w), blood)


func _spray(
	mask: Texture2D, count: int, spread: float, reach: float, base: float, r: float, w: float
) -> void:
	for i: int in count:
		var angle := base + lerpf(-spread, spread, i / float(count - 1))
		var p := Vector2.from_angle(angle) * r * reach * (0.6 + 0.11 * ((i * 7) % 5))
		var size := Vector2(6, 7)
		var turn := angle
		if mask == _spark:
			size = Vector2(9, 18)
		elif kind == &"wood":
			size = Vector2(3, 14)
			turn += r * sin(i * 7.0)
		elif mask == _chip:
			turn += r * i
			if kind == &"glass":
				size = Vector2(5, 11)
		else:
			size = Vector2(9, 12)
		_dab(mask, p, turn, size * w, _tint)


func _dab(mask: Texture2D, at: Vector2, angle: float, size: Vector2, dye: Color) -> void:
	draw_set_transform(at, angle - PI / 2)
	draw_texture_rect(mask, Rect2(-size * 0.5, size), false, dye)
