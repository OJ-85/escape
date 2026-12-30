class_name UiTooltip
extends PanelContainer
## More about the control in focus, beside it, for whoever stays there for a moment. It works
## with a gamepad as with a mouse, because pointing at a control focuses it. Any press closes it.
##
## The text is asked for when it is needed, one line for each entry. Without any, nothing shows.

const WIDTH: float = 420.0
const GAP: float = 12.0
const EDGE: float = 16.0
## Above everything else on the same layer.
const IN_FRONT: int = 200

var _lines: Callable = Callable()
var _rows: VBoxContainer = UiKit.column(6)
var _waited: float = -1.0
var _tuning: TuningTable = Content.tuning(&"ui")


## `lines` returns a PackedStringArray.
static func attach(control: Control, lines: Callable) -> UiTooltip:
	var tip: UiTooltip = UiTooltip.new()
	tip._lines = lines
	control.add_child(tip, false, Node.INTERNAL_MODE_BACK)
	control.focus_entered.connect(tip._wait)
	control.focus_exited.connect(tip._close)
	return tip


func _init() -> void:
	theme_type_variation = &"ToastPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Out of the scrolling lists that would cut it off.
	top_level = true
	z_index = IN_FRONT
	visible = false
	add_child(_rows)


func _ready() -> void:
	set_process(false)
	if (get_parent() as Control).has_focus():
		_wait()


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event is InputEventMouseMotion:
		_close()


func _process(delta: float) -> void:
	_waited += delta
	if _waited >= _tuning.number("tooltip.delay_seconds"):
		set_process(false)
		_open()


func _wait() -> void:
	_waited = 0.0
	set_process(true)


func _close() -> void:
	set_process(false)
	visible = false


func _open() -> void:
	var control: Control = get_parent() as Control
	if not control.is_visible_in_tree():
		return
	var lines: PackedStringArray = _lines.call()
	if lines.is_empty():
		return
	for old: Node in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	var width: float = 0.0
	for line: String in lines:
		var label: Label = UiKit.plain_label(line)
		_rows.add_child(label)
		width = maxf(width, minf(label.get_minimum_size().x, WIDTH))
	for label: Label in _rows.get_children():
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = width
	_cover_what_is_below()
	# Shown one frame later, when the height of the wrapped text is known.
	modulate.a = 0.0
	visible = true
	await get_tree().process_frame
	if visible:
		_place(control)
		modulate.a = 1.0


## The panel of notifications lets the game shine through, but here there is text below.
func _cover_what_is_below() -> void:
	remove_theme_stylebox_override(&"panel")
	var plate: StyleBoxFlat = get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	plate.bg_color.a = 1.0
	add_theme_stylebox_override(&"panel", plate)


## To the right of the control, or to the left where there is no room.
func _place(control: Control) -> void:
	# On its own it does not follow the interface size.
	scale = control.get_global_transform().get_scale()
	reset_size()
	var around: Rect2 = control.get_global_rect()
	var area: Vector2 = size * scale
	var screen: Vector2 = get_viewport_rect().size
	var at: Vector2 = Vector2(around.end.x + GAP, around.position.y)
	if at.x + area.x > screen.x - EDGE:
		at.x = maxf(around.position.x - GAP - area.x, EDGE)
	at.y = clampf(at.y, EDGE, maxf(screen.y - EDGE - area.y, EDGE))
	global_position = at
