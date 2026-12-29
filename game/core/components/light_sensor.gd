class_name LightSensor
extends Node2D
## How brightly an entity is lit. The senses feature writes it; everyone else reads it.

signal exposure_changed(exposure: float, uv: float)

const KEY: StringName = &"light"

## Visible light from 0 (black) to 1 (daylight). Full daylight until something measures it.
var exposure: float = 1.0
## Ultraviolet light from 0 to 1. This is what burns the Pale.
var uv: float = 0.0


static func of(node: Node) -> LightSensor:
	return Components.find(node, KEY) as LightSensor


func _enter_tree() -> void:
	Components.register(self, KEY)
	add_to_group(Groups.LIGHT_SENSOR)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func set_light(new_exposure: float, new_uv: float) -> void:
	if is_equal_approx(new_exposure, exposure) and is_equal_approx(new_uv, uv):
		return
	exposure = clampf(new_exposure, 0.0, 1.0)
	uv = clampf(new_uv, 0.0, 1.0)
	exposure_changed.emit(exposure, uv)
