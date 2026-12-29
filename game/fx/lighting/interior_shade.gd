class_name InteriorShade
extends Node2D
## A roofed rectangle that keeps daylight out, such as a room or a den. Lamps inside still
## work, because this takes away only the sky's share of the light. Do not overlap two.

const GROUP: StringName = &"lighting_interior"
## Enough that the soft edge of the texture stays thinner than a wall.
const TEXELS: int = 64
## Where the darkness shines from, in world units: so far that it falls the same way everywhere
## in the room, and high, because at 0 height it would pass over floors that have a normal map.
## Not from straight above, where shiny floors would mirror it and turn black.
const FROM: Vector3 = Vector3(35000.0, -35000.0, 85735.0)

static var _white: ImageTexture = null

## In world units. The node is the centre.
@export var size: Vector2 = Vector2(128.0, 128.0)
## Share of the daylight that gets in, through windows and gaps.
@export_range(0.0, 1.0) var daylight: float = 0.1

var level: Layers.Level = Layers.Level.STREET
## Under which SeenRooms remembers it. Maps give their rooms one that lasts.
var id: String = ""

var _dark: PointLight2D = null


func _ready() -> void:
	add_to_group(GROUP)
	if id == "":
		id = "%s%d" % [SeenRooms.UNNAMED, get_instance_id()]
	if _white == null:
		var image: Image = Image.create_empty(TEXELS, TEXELS, false, Image.FORMAT_L8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	_dark = PointLight2D.new()
	_dark.texture = _white
	_dark.scale = size / TEXELS
	# The light stands far away, and its picture is moved back over the room.
	_dark.position = Vector2(FROM.x, FROM.y)
	_dark.offset = -_dark.position / _dark.scale
	_dark.height = FROM.z
	_dark.energy = FROM.length() / FROM.z
	_dark.blend_mode = Light2D.BLEND_MODE_SUB
	_dark.enabled = false
	add_child(_dark)
	LevelBody.follow(self, _apply_level)


## Whether a place on a level is under a roof.
static func is_over(tree: SceneTree, point: Vector2, on_level: Layers.Level) -> bool:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var roof: InteriorShade = node as InteriorShade
		if roof.level == on_level and roof.covers(point):
			return true
	return false


func area() -> Rect2:
	return Rect2(global_position - size / 2.0, size)


func cells() -> Vector2i:
	return Vector2i((size / Units.PER_METRE).ceil())


func covers(point: Vector2) -> bool:
	return Rect2(-size / 2.0, size).has_point(to_local(point))


## Called by LightingSystem with all light of the sky on screen, sun and moon included.
func shade(ambient: Color) -> void:
	_dark.color = Color(ambient * (1.0 - daylight), 1.0)
	_dark.enabled = daylight < 1.0


## Without shade, for sandboxes that show plain light.
func clear() -> void:
	_dark.enabled = false


func _apply_level(new_level: Layers.Level) -> void:
	level = new_level
	_dark.range_item_cull_mask = Layers.light_bit(level)
