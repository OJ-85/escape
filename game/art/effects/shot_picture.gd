class_name ShotPicture
extends Node2D
## One load leaving the barrel. Scatter pellets share the flash, smoke and spent case.

const WIDTHS := {
	&"weapon.shotgun": 1.35, &"weapon.pistol": 0.9, &"weapon.rifle": 1.2, &"weapon.flare_gun": 1.1
}

var gun: StringName
var age := 0.0
var _width: float
var _flash: float
var _spark := Assets.texture(&"sprite.fx.particle_spark")
var _cloud := Assets.texture(&"sprite.fx.particle_soft")


func _init(id: StringName, way: Vector2, level: Layers.Level) -> void:
	gun = id
	_width = WIDTHS.get(id, 1.0) as float
	_flash = AccessFlash.amount()
	rotation = way.angle()
	z_index = ArtEffects.PARTICLE_Z
	light_mask = Layers.light_bit(level)


func _process(delta: float) -> void:
	age += delta
	if age >= 1.8:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var shotgun := gun == &"weapon.shotgun"
	var flare := gun == &"weapon.flare_gun"
	if age < 0.11 and _flash > 0:
		var tint := Color("ff6636") if flare else Color("ffce7e")
		var spread := 0.48 if shotgun else 0.25
		var length: float = [30., 21., 10.][mini(2, floori(age * 24))] as float
		tint.a = _flash * (1. - age / 0.11)
		for index: int in range(-2, 3):
			draw_set_transform(Vector2.ZERO, index * spread - PI / 2)
			var extent := length * _width * (1.0 if index == 0 else .60)
			draw_texture_rect(_spark, Rect2(-12, 0, 24, extent), false, tint)
		var core := 16. * _width
		draw_set_transform(Vector2.ZERO, 0)
		draw_texture_rect(
			_cloud, Rect2(-core / 2, -core / 2, core, core), false, Color(1., .98, .8, tint.a)
		)
	# Keep the drifting muzzle smoke visible even at zero flashes.
	if age < 0.6:
		for i: int in 3:
			var size := _width * (7 + age * 18 + i * 2)
			var at := Vector2(i * 4 + age * (15 + 10 * i), sin(i * 4. + age * 7.) * age * 10)
			draw_set_transform(at, age * 2 + i)
			var dye := Color("db957c") if flare else Color("b9b3a5")
			draw_texture_rect(
				_cloud,
				Rect2(-size / 2, -size / 2, size, size),
				false,
				Color(dye, .43 * (1. - age / .6))
			)
	var delay := (
		0.56 if shotgun else (0.28 if gun == &"weapon.rifle" else (0.32 if flare else 0.025))
	)
	if age >= delay:
		_case(age - delay, shotgun or flare)


func _case(seconds: float, large: bool) -> void:
	var phase := minf(1., seconds / .46)
	var bounce := absf(sin(phase * TAU)) * (1. - phase)
	var at := Vector2(-13 - 9 * phase, 24 * phase + 5)
	var ink := Color("211d1a")
	var brass := Color("dfb46b")
	var body := Color("ab4732") if large else brass
	var size := Vector2(7 if large else 5, 3 if large else 2)
	var spin := phase * 11.
	var fade := clampf((1.8 - age) * 2.5, 0., 1.)
	draw_set_transform(at, spin)
	draw_rect(Rect2(-size / 2, size), Color(ink, 0.42 * fade))
	draw_set_transform(
		at + Vector2.UP.rotated(-rotation) * bounce * 11., spin, Vector2.ONE * (1. + bounce * .65)
	)
	draw_rect(Rect2(-size / 2 - Vector2.ONE, size + Vector2.ONE * 2), Color(ink, fade))
	draw_rect(Rect2(-size / 2, size), Color(body, fade))
	draw_rect(Rect2(-size / 2, Vector2(1.7, size.y)), Color(brass, fade))
	draw_line(-size / 2, Vector2(size.x / 2, -size.y / 2), Color(1, .95, .7, fade * .9), 0.7)
