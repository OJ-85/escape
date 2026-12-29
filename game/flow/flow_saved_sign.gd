class_name FlowSavedSign
extends Label
## Says for a moment that the run was saved. Part of the display.

const SHOW_SECONDS: float = 1.6

var _left: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	modulate.a = 0.0
	text = &"flow.save.saved"
	Services.save.saved.connect(_on_saved)


func _process(delta: float) -> void:
	_left -= delta
	modulate.a = clampf(_left / 0.4, 0.0, 0.7)


func _on_saved(_slot: StringName) -> void:
	_left = SHOW_SECONDS
