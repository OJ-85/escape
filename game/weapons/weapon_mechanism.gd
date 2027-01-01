class_name WeaponMechanism
extends Node2D
## Draw moving pieces from the same lit picture as the weapon. Coordinates here are
## pixels in the source art. The hand supplies pivot, scale, rotation and light mask.

var coating: Texture2D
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
			_part(Rect2(10, 5, 31, 6))
			_part(Rect2(0, 0, 44, 16), -8 * travel)
		&"shotgun":
			_part(Rect2(0, 0, 67, 20))
			_part(Rect2(96, 0, 32, 20))
			_part(Rect2(97, 0, 21, 20), -30)
			_part(Rect2(97, 0, 12, 20), -12)
			_part(Rect2(67, 0, 29, 20), -14 * travel)
		&"rifle":
			_part(Rect2(0, 0, 144, 13))
			_part(Rect2(51, 13, 12, 7), -16 * travel)
			_part(Rect2(44, 5, 24, 8), -16 * travel)
		&"flare":
			_part(Rect2(0, 0, 20, 20))
			draw_rect(Rect2(18, 6, 14, 8), Color("b88948"))
			_part(Rect2(20, 0, 28, 20), 8 * travel)
		&"crossbow":
			_draw_crossbow()


func _draw_crossbow() -> void:
	# Leave the stirrup under the boot. Slice down the sloping inner
	# edges of the limbs to exclude the taut string baked into the still.
	var centre := Vector2(51 + 28 * travel, 48)
	for y: float in [7.0, 89.0]:
		draw_line(Vector2(79, y), centre, Color("45392d"), 2, true)
	_part(Rect2(0, 42, 48, 12))
	_part(Rect2(48, 42, 51, 12))
	for top: float in [0.0, 54.0]:
		for line: int in range(0, 42, 3):
			var y := top + line
			var edge := 74 + floorf(minf(y, 93 - y) * .28)
			_part(Rect2(edge, y, 112 - edge, 3))
	_part(Rect2(99, 42, 13, 12))
	draw_rect(Rect2(48, 45, 50, 6), Color("58402c"))
	if travel < .2:
		_part(Rect2(49, 45, 50, 6), 25 * travel)


func _part(pixels: Rect2, offset_x: float = 0) -> void:
	var dest := Rect2(pixels.position + Vector2.RIGHT * offset_x, pixels.size)
	draw_texture_rect_region(_gun.texture, dest, pixels)
	if coating != null:
		draw_texture_rect_region(coating, dest, pixels)
