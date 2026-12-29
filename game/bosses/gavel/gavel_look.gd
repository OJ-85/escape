class_name GavelLook
extends HumanMachineLook
## Gavel's picture. Its shadow falls away from it in the air and comes together on the ground.

const PICTURE: StringName = &"sprite.buffer.gavel"
const LIFT: float = 26.0
const ROTORS: Array[Vector2] = [
	Vector2(25, 22), Vector2(25, -22), Vector2(-25, 22), Vector2(-25, -22)
]

var height: float = 1.0:
	set(value):
		if not is_equal_approx(value, height):
			height = value
			queue_redraw()

var _turn: float = 0.0


func _process(delta: float) -> void:
	if _is_broken:
		return
	# Down on the ground the rotors only twitch.
	_turn += delta * lerpf(5.0, 34.0, height)
	queue_redraw()


func _draw() -> void:
	# The shadow stays on the same side whichever way the machine turns.
	var away: Vector2 = Vector2(0.6, 1.0).normalized().rotated(-global_rotation) * LIFT * height
	draw_circle(away, lerpf(34.0, 26.0, height), Color(0, 0, 0, lerpf(0.5, 0.28, height)))
	var size: float = 1.0 + 0.16 * height
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Units.ART_SCALE * size)
	var texture: Texture2D = Assets.texture(PICTURE)
	_pictures[PICTURE] = texture
	draw_texture(texture, -Assets.pivot(PICTURE), colour.darkened(0.55 if _is_broken else 0.0))
	draw_set_transform(Vector2.ZERO)
	if not _is_broken:
		for corner: Vector2 in ROTORS:
			var blade: Vector2 = Vector2.from_angle(_turn + corner.x) * 11.0
			draw_line(corner - blade, corner + blade, Color(0.8, 0.85, 0.9, 0.5), 1.6)
	_draw_eye(Vector2(14, 0), 3.4)
