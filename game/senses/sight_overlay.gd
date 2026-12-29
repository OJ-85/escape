class_name SightOverlay
extends Node2D
## Covers the screen and draws what a SightField does not see as grey memory.

const SHADER: Shader = preload("res://game/fx/lighting/sight_memory.gdshader")
## Above every height level, below the interface.
const Z: int = 1000
## The camera may still move after this node has placed itself, so cover a little more.
const MARGIN: float = 0.15

var _cone_texture: ImageTexture = null
var _near_texture: ImageTexture = null
var _material: ShaderMaterial = ShaderMaterial.new()
var _tuning: TuningTable = Content.tuning(&"senses")


func _init() -> void:
	top_level = true
	z_as_relative = false
	z_index = Z
	_material.shader = SHADER
	material = _material


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2.ONE), Color.WHITE)


func show_field(field: SightField, fog: float, ambient: Color) -> void:
	_cone_texture = _upload(_cone_texture, field.cone_rays)
	_near_texture = _upload(_near_texture, field.near_rays)
	_set_values(
		{
			"cone_rays": _cone_texture,
			"near_rays": _near_texture,
			"origin": field.origin,
			"facing": field.facing,
			"half_angle": field.half_angle,
			"angle_edge": deg_to_rad(_tuning.number("sight.edge_degrees")),
			"sight_range": field.full_range,
			"range_edge": Units.m(_tuning.number("sight.edge_m")),
			"near_radius": field.near_radius,
			"near_edge": Units.m(_tuning.number("sight.near_edge_m")),
			"wall_reveal": Units.m(_tuning.number("sight.wall_reveal_m")),
			"memory_brightness": _tuning.number("memory.brightness"),
			"memory_colour": _tuning.number("memory.colour_kept"),
			"fog": fog,
			"fog_colour": ambient * 0.62,
		}
	)


func fill_screen() -> void:
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	view = view.grow(maxf(view.size.x, view.size.y) * MARGIN)
	global_transform = Transform2D(0.0, view.size, 0.0, view.position)


func _set_values(values: Dictionary[String, Variant]) -> void:
	for key: String in values:
		_material.set_shader_parameter(key, values[key])


func _upload(texture: ImageTexture, rays: PackedFloat32Array) -> ImageTexture:
	var image: Image = Image.create_from_data(
		rays.size(), 1, false, Image.FORMAT_RF, rays.to_byte_array()
	)
	if texture == null or texture.get_width() != rays.size():
		return ImageTexture.create_from_image(image)
	texture.update(image)
	return texture
