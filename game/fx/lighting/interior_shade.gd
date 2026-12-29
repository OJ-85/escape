class_name InteriorShade
extends PointLight2D
## A roofed rectangle that keeps daylight out, such as a room or a den. Lamps inside still
## work, because this takes away only the sky's share of the light. Do not overlap two.

const GROUP: StringName = &"lighting_interior"
## Enough that the soft edge of the texture stays thinner than a wall.
const TEXELS: int = 64

static var _white: ImageTexture = null

## In world units. The node is the centre.
@export var size: Vector2 = Vector2(128.0, 128.0)
## Share of the daylight that gets in, through windows and gaps.
@export_range(0.0, 1.0) var daylight: float = 0.1

var level: Layers.Level = Layers.Level.STREET


func _ready() -> void:
	add_to_group(GROUP)
	if _white == null:
		var image: Image = Image.create_empty(TEXELS, TEXELS, false, Image.FORMAT_L8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	texture = _white
	scale = size / TEXELS
	blend_mode = Light2D.BLEND_MODE_SUB
	enabled = false
	LevelBody.follow(self, _apply_level)


## Whether a place on a level is under a roof.
static func is_over(tree: SceneTree, point: Vector2, on_level: Layers.Level) -> bool:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var roof: InteriorShade = node as InteriorShade
		if roof.level == on_level and roof.covers(point):
			return true
	return false


func covers(point: Vector2) -> bool:
	return Rect2(Vector2.ONE * -TEXELS / 2.0, Vector2.ONE * TEXELS).has_point(to_local(point))


## Called by LightingSystem with the ambient colour on screen.
func shade(ambient: Color) -> void:
	color = Color(ambient * (1.0 - daylight), 1.0)
	enabled = daylight < 1.0


func _apply_level(new_level: Layers.Level) -> void:
	level = new_level
	range_item_cull_mask = Layers.light_bit(level)
