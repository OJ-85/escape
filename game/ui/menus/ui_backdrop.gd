class_name UiBackdrop
extends ColorRect
## The view behind the main menu, drawn by a shader: the wall at night and its searchlights.

const SHADER: Shader = preload("res://game/ui/menus/ui_backdrop.gdshader")

const DIMMED: float = 0.3
const DIM_PER_SECOND: float = 6.0

## Set while something with more text than the title stands in front.
var dimmed: bool = false

var _seconds: float = 0.0
var _brightness: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	material = look


## Counts its own time instead of using TIME, so that screenshots come out the same.
func _process(delta: float) -> void:
	_seconds += delta
	var look: ShaderMaterial = material as ShaderMaterial
	_brightness = move_toward(_brightness, DIMMED if dimmed else 1.0, delta * DIM_PER_SECOND)
	look.set_shader_parameter(&"seconds", _seconds)
	look.set_shader_parameter(&"brightness", _brightness)
	look.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))
