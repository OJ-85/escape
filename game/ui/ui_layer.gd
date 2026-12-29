class_name UiLayer
extends CanvasLayer
## A canvas layer whose content follows the interface scale. Put controls below `root`,
## which always covers the screen. The world behind it is not scaled.

const SCALE: StringName = &"setting.interface.scale"

var root: Control = Control.new()


func _init() -> void:
	root.name = "Root"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(root)
	get_viewport().size_changed.connect(_fit)
	Events.app.setting_changed.connect(_on_setting_changed)
	_fit()


func _fit() -> void:
	var factor: float = Settings.number(SCALE)
	root.scale = Vector2.ONE * factor
	root.size = get_viewport().get_visible_rect().size / factor


func _on_setting_changed(id: StringName, _value: Variant) -> void:
	if id == SCALE and is_inside_tree():
		_fit()
