class_name PhotoLook
extends ColorRect
## Lays the chosen look over the picture.

const SHADER: Shader = preload("res://game/photo/photo.gdshader")
const FRAMES: Array[StringName] = [&"none", &"bars", &"print"]
## Colour kept, contrast, grain and tint.
const LOOKS: Dictionary[StringName, Dictionary] = {
	&"plain": {},
	&"film": {"colour": 0.65, "contrast": 1.12, "grain": 0.09, "tint": Color(1.08, 1.0, 0.86)},
	&"black_white": {"colour": 0.0, "contrast": 1.25, "grain": 0.05},
	&"cold": {"colour": 0.8, "tint": Color(0.86, 0.98, 1.16)},
	&"warm": {"colour": 1.05, "tint": Color(1.16, 1.0, 0.82)},
	&"faded": {"colour": 0.45, "contrast": 0.82, "tint": Color(1.04, 1.02, 1.0)},
}
const PLAIN: Dictionary = {"colour": 1.0, "contrast": 1.0, "grain": 0.0, "tint": Color.WHITE}
const DARK_EDGES: float = 0.75


func _init() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	material = look
	resized.connect(func() -> void: _give(&"ratio", size.x / maxf(size.y, 1.0)))


func show_look(look: StringName) -> void:
	for value: String in PLAIN:
		_give(StringName(value), LOOKS[look].get(value, PLAIN[value]))


func show_light(factor: float) -> void:
	_give(&"light", factor)


func show_edges(dark: bool) -> void:
	_give(&"edges", DARK_EDGES if dark else 0.0)


func show_frame(frame: StringName) -> void:
	_give(&"frame", FRAMES.find(frame))


func _give(value: StringName, to: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(value, to)
