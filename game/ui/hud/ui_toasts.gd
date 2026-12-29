class_name UiToasts
extends VBoxContainer
## Short notifications in the top right corner. The same message twice counts up instead of
## filling the screen. They also show over screens that pause the game.

const MARGIN: float = 40.0
const GAP: int = 8


## One message on screen.
class Toast:
	extends PanelContainer
	var message: String = ""
	var count: int = 1
	var left: float = 0.0
	var label: Label = null

	func _init(text: String) -> void:
		message = text
		theme_type_variation = &"ToastPanel"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_END
		label = UiKit.plain_label(text)
		add_child(label)

	func repeat() -> void:
		count += 1
		label.text = "%s  ×%d" % [message, count]


var _tuning: TuningTable = Content.tuning(&"ui")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -MARGIN
	offset_right = -MARGIN
	offset_top = MARGIN
	Events.ui.toast_requested.connect(_show)


func _process(delta: float) -> void:
	var fade: float = _tuning.number("toasts.fade_per_second")
	for toast: Toast in get_children():
		toast.left -= delta
		toast.modulate.a = clampf(toast.left * fade, 0.0, 1.0)
		if toast.left <= 0.0:
			_remove(toast)


func _show(text_key: StringName, params: Dictionary) -> void:
	var text: String = Localization.text(text_key, params)
	for toast: Toast in get_children():
		if toast.message == text:
			toast.repeat()
			toast.left = _tuning.number("toasts.seconds")
			return
	if get_child_count() >= _tuning.integer("toasts.max"):
		_remove(get_child(0))
	var added: Toast = Toast.new(text)
	added.left = _tuning.number("toasts.seconds")
	add_child(added)


func _remove(toast: Node) -> void:
	remove_child(toast)
	toast.queue_free()
