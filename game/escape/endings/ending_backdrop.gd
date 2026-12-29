class_name EndingBackdrop
extends ColorRect
## The view behind an epilogue: the skyline of Calder, in one of four moods.

const SHADER: Shader = preload("res://game/escape/endings/ending_backdrop.gdshader")
## Sky, glow at the horizon, fire, and ash or snow in the air.
const MOODS: Dictionary[StringName, Array] = {
	&"dark": [Color(0.03, 0.038, 0.055), Color(0.1, 0.08, 0.06), 0.0, 0.0],
	&"dawn": [Color(0.13, 0.155, 0.19), Color(0.62, 0.42, 0.25), 0.0, 0.0],
	&"fire": [Color(0.075, 0.035, 0.028), Color(0.72, 0.26, 0.08), 1.0, 0.6],
	&"ash": [Color(0.15, 0.148, 0.145), Color(0.2, 0.18, 0.165), 0.0, 1.0],
}
const PARAMETERS: Array[StringName] = [&"sky", &"glow", &"fire", &"falling"]

var _seconds: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	material = look
	set_mood(&"dark", 0.0)


## Counts its own time instead of using TIME, so that screenshots come out the same.
func _process(delta: float) -> void:
	_seconds += delta
	var look: ShaderMaterial = material as ShaderMaterial
	look.set_shader_parameter(&"seconds", _seconds)
	look.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))


func set_brightness(brightness: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"brightness", brightness)


func set_mood(mood: StringName, fade_seconds: float) -> void:
	var look: ShaderMaterial = material as ShaderMaterial
	var values: Array = MOODS[mood]
	if fade_seconds <= 0.0 or not is_inside_tree():
		for index: int in PARAMETERS.size():
			look.set_shader_parameter(PARAMETERS[index], values[index])
		return
	var fade: Tween = create_tween().set_parallel()
	for index: int in PARAMETERS.size():
		var path: NodePath = NodePath("shader_parameter/%s" % PARAMETERS[index])
		fade.tween_property(look, path, values[index], fade_seconds)
