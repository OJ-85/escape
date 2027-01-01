class_name UiToasts
extends VBoxContainer
## Short notifications in the top right corner. The same message twice counts up instead of
## filling the screen. They wait while a whole page covers the game, or they would shine through
## its headings.

## Longer ones wrap, so that they never reach what stands in the middle.
const WIDTH: float = 420.0
const GAP: int = 8
## Pages that fill the screen.
const PAGES: Array[StringName] = [
	&"pause", &"journal", &"crafting", &"map", &"settings", &"escape_board"
]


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
		draw.connect(UiFieldPrint.stamp.bind(self, 1))

	## Known only here, where the label has its font.
	func _ready() -> void:
		_fit()

	func repeat() -> void:
		count += 1
		label.text = "%s  ×%d" % [message, count]
		_fit()

	func _fit() -> void:
		var letters: int = label.get_theme_font_size(&"font_size")
		var font: Font = label.get_theme_font(&"font")
		var left_side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
		var needed: float = font.get_string_size(label.text, left_side, -1, letters).x
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.custom_minimum_size.x = 0.0
		if needed > WIDTH:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = WIDTH


var _tuning: TuningTable = Content.tuning(&"ui")
var _open_pages: Array[StringName] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	Events.ui.toast_requested.connect(_show)
	Events.ui.screen_opened.connect(_on_screen_opened)
	Events.ui.screen_closed.connect(_on_screen_closed)
	Events.app.flow_changed.connect(_on_flow_changed)


func _process(delta: float) -> void:
	visible = _open_pages.is_empty()
	if not visible:
		return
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


func _on_screen_opened(screen: StringName) -> void:
	if screen in PAGES:
		_open_pages.append(screen)


func _on_screen_closed(screen: StringName) -> void:
	_open_pages.erase(screen)


## Some pages go away together with the pause and do not say so.
func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if GameFlow.state == GameFlow.State.PLAYING:
		_open_pages.clear()


func _remove(toast: Node) -> void:
	remove_child(toast)
	toast.queue_free()
