class_name WeaponMods
extends Node2D
## Fittings sit over the hand sprite. Only the thin layer of dirt and blood
## travels with the moving parts. Leave the shared lit texture intact.

const STEEL := Color("a9b0b2")
const DARK := Color("2b2a2a")
const COPPER := Color("bc7540")
const LINEN := Color("b3ab95")

var coating: Texture2D
var wear := 0
var bloody := false
var fitted: Array[StringName] = []
var _sprite: Sprite2D
var _moving: WeaponMechanism
var _weapon: WeaponStack


func _init(pic: Sprite2D, mechanism: WeaponMechanism = null) -> void:
	_sprite = pic
	position = pic.offset
	light_mask = pic.light_mask
	_moving = mechanism
	if mechanism != null:
		mechanism.visibility_changed.connect(queue_redraw)
	pic.add_child(self)


func follow(hands: WeaponHands) -> void:
	_weapon = hands.weapon
	hands.changed.connect(refresh)
	MeleeAttacker.of(hands).move_landed.connect(_landed)
	refresh()


func refresh() -> void:
	if is_queued_for_deletion() or _sprite.is_queued_for_deletion():
		return
	fitted.clear()
	for mod: WeaponModDef in _weapon.mods():
		if mod != null:
			fitted.append(mod.id)
	var ratio := _weapon.condition()
	var level := 0
	if ratio < WeaponStack.tuning().number("wear.weakens_below"):
		level = 2 if ratio < WeaponStack.tuning().number("wear.jams_below") else 1
	apply_finish(level, bloody and ratio < 1)
	queue_redraw()


func _landed(target: Node, info: DamageInfo) -> void:
	if is_queued_for_deletion() or _sprite.is_queued_for_deletion():
		return
	if (
		info.meta.get(CombatDamage.META_MOVE) == MeleeMoveset.SHOVE
		or CombatImpact.was_blocked(info)
	):
		return
	if CombatBody.of(target) != null and info.amount > 0:
		apply_finish(wear, true)


func apply_finish(level: int, stained: bool) -> void:
	if wear == level and bloody == stained:
		return
	wear = level
	bloody = stained
	coating = null
	if level > 0 or stained:
		coating = _stipple(_sprite.texture as CanvasTexture)
	if _moving != null:
		_moving.coating = coating
		_moving.queue_redraw()
	queue_redraw()


func _stipple(surface: CanvasTexture) -> Texture2D:
	var mask := surface.diffuse_texture.get_image()
	if mask == null or mask.is_empty():
		return null
	# The headless renderer may return the same Image on repeated reads.
	mask = mask.duplicate() as Image
	mask.convert(Image.FORMAT_RGBA8)
	var width := mask.get_width()
	for y: int in mask.get_height():
		for x: int in width:
			var pixel := mask.get_pixel(x, y)
			var alpha := pixel.a
			var colour := Color.TRANSPARENT
			if alpha > .65:
				# Break the edges of several broad patches with the painted grain.
				var grain := (x * 23 + y * 31 + x * y * 3) % 37
				var patch := sin(x * .36 + y * .21) + cos(x * .17 - y * .52) + grain * .021
				var scratch := (x * 2 + y + floori(x * .15)) % 29
				if wear > 0 and patch > 2.4 - wear * .72:
					colour = LINEN if scratch < 3 or grain < 7 else Color("603621")
					colour.a = (.55 + wear * .15) * alpha
				# Long guns strike with the stock when swung.
				var end := width - x if _moving != null else x
				if bloody and end > width * (.76 + .065 * patch - grain * .003):
					colour = Color("6e1512").lerp(Color("390c0b"), 1.0 - pixel.v)
					colour.a = (.62 + grain * .009) * alpha
			mask.set_pixel(x, y, colour)
	mask.generate_mipmaps()
	var layer := ImageTexture.create_from_image(mask)
	layer.set_size_override(Vector2i(surface.get_size()))
	return layer


func _draw() -> void:
	if coating != null and (_moving == null or not _moving.visible):
		draw_texture(coating, Vector2.ZERO)
	var length := _sprite.texture.get_width()
	var grip := -_sprite.offset.x
	# Two fittings may be present at once, including two windings.
	var winding_x := lerpf(grip, length, .34)
	for id: StringName in fitted:
		var middle := -position.y
		draw_set_transform(Vector2(0, middle))
		match id:
			&"mod.suppressor":
				_band(length + 5, 28, 11, Color("46484a"))
				for x: int in [-5, 0, 14]:
					_band(length + x, 2, 10, STEEL)
			&"mod.laser_sight":
				_band(length - 15, 14, 7, Color("484749"), -6)
				_band(length - 8, 4, 5, Color("f6ae45"), -6)
			&"mod.extended_magazine":
				_band(grip + 3, 10, 10, DARK, 7)
				_band(grip + 3, 10, 2, STEEL, 11)
			&"mod.grip_tape":
				for n: int in 5:
					draw_set_transform(Vector2(grip - 9 + n * 4, middle), -.17)
					_band(0, 4, 15, LINEN)
			&"mod.uv_strip":
				_band(length - 20, 20, 6, DARK, -2)
				_band(length - 20, 18, 4, Color("8d6bff"), -2)
			&"mod.weighted_head":
				_band(length - 13, 12, 18, DARK)
				_band(length - 13, 8, 15, STEEL)
			&"mod.reinforced_core":
				_band(grip + 20, 26, 4, STEEL, -4)
			&"mod.caustic_edge":
				_band(length - 16, 21, 4, Color("a7b36d"), 5)
			&"mod.serrated_edge":
				for n: int in 5:
					draw_line(
						Vector2(length - 29 + n * 5, 3), Vector2(length - 26 + n * 5, 9), STEEL, 3
					)
			&"mod.burn_wrap", &"mod.shock_coil", &"mod.barbed_wire":
				_winding(winding_x, id)
				winding_x += 20


func _band(x: float, width: float, height: float, tint: Color, y: float = 0) -> void:
	var box := Rect2(x - width / 2, y - height / 2, width, height)
	draw_rect(box.grow(.9), Color("171614"))
	draw_rect(box, tint.darkened(.44))
	draw_rect(Rect2(box.position, Vector2(width, height * .67)), tint)
	var sheen := Vector2(0, height * .26)
	draw_line(
		box.position + sheen, box.position + sheen + Vector2.RIGHT * width, tint.lightened(.38), 1.1
	)


func _winding(x: float, id: StringName) -> void:
	if id == &"mod.burn_wrap":
		_band(x, 16, 13, Color("68391e"))
		for i: int in 3:
			draw_set_transform(Vector2(x - 5 + 5 * i, -position.y), .29)
			_band(0, 5, 15, Color("cb7036"))
	elif id == &"mod.shock_coil":
		_band(x, 17, 15, DARK)
		for i: int in 4:
			_band(x - 6 + 4 * i, 2, 14, COPPER)
		_band(x, 9, 4, Color("82cfdb"), -8)
	else:
		for i: int in 2:
			var start := x - 8 + 8 * i
			for side: int in [-1, 1]:
				var a := Vector2(start, -10 * side)
				var b := Vector2(start + 8, 10 * side)
				draw_line(a, b, DARK, 4)
				draw_line(a, b, STEEL, 2)
				draw_line(a + Vector2(-2, 2), a + Vector2(4, -2), STEEL, 1.5)
