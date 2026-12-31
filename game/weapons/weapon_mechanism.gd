class_name WeaponMechanism
extends Node2D
## Draw moving pieces from the same lit picture as the weapon. Coordinates here are
## pixels in the source art. The hand supplies pivot, scale, rotation and light mask.

var travel: float = 0.0
var _kind: StringName
var _gun: Sprite2D


func _init(gun: Sprite2D, kind: StringName) -> void:
	_gun = gun
	_kind = kind
	position = gun.offset
	material = gun.material
	light_mask = gun.light_mask
	gun.add_child(self)
	hide()


func move(amount: float) -> void:
	amount = clampf(amount, 0, 1)
	if is_equal_approx(amount, travel):
		return
	travel = amount
	visible = amount > 0
	_gun.self_modulate.a = 0.0 if visible else 1.0
	queue_redraw()


func _draw() -> void:
	match _kind:
		&"pistol":
			_part(Rect2(7, 4, 36, 8))
			_part(Rect2(0, 0, 44, 16), -8 * travel)
		&"shotgun":
			_part(Rect2(0, 0, 70, 20))
			_part(Rect2(95, 0, 33, 20))
			draw_rect(Rect2(67, 6, 30, 8), Color("464b55"))
			_part(Rect2(70, 0, 25, 20), -14 * travel)
		&"rifle":
			_part(Rect2(0, 0, 144, 12))
			_part(Rect2(43, 12, 16, 8), -16 * travel)
			_part(Rect2(41, 6, 28, 6), -16 * travel)
		&"flare":
			_part(Rect2(0, 0, 12, 20))
			draw_rect(Rect2(9, 6, 14, 8), Color("e4b26c"))
			_part(Rect2(12, 0, 36, 20), 8 * travel)
		&"crossbow":
			# The boot braces the wire stirrup while the string is being pulled back.
			draw_polyline(
				PackedVector2Array(
					[Vector2(94, 41), Vector2(118, 39), Vector2(118, 57), Vector2(94, 55)]
				),
				Color("b1a488"),
				2,
				true
			)
			var centre := Vector2(49 + 26 * travel, 48)
			for y: float in [7.0, 89.0]:
				draw_line(Vector2(76, y), centre, Color("3a3130"), 1.8, true)
			_part(Rect2(71, 0, 41, 96))
			_part(Rect2(0, 42, 71, 12))
			draw_rect(Rect2(48, 46, 49, 4), Color("826446"))
			if travel < .2:
				_part(Rect2(49, 45, 63, 6), 25 * travel)


func _part(pixels: Rect2, offset_x: float = 0) -> void:
	draw_texture_rect_region(
		_gun.texture, Rect2(pixels.position + Vector2.RIGHT * offset_x, pixels.size), pixels
	)
