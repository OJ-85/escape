class_name OpeningScreen
extends UiScreen
## A few lines before a new game: who the player is, and who is not there any more. They come
## one by one. Accept shows the next one at once, back skips them all.

signal finished

const WIDTH: float = 1400.0
const FONT_SIZE: int = 32
const GAP: int = 26
const KEY: String = "opening.line_%d"

var _lines: Array[Label] = []
var _shown: int = 0
var _until_next: float = 0.0
var _next: Button = null
var _is_over: bool = false


func _init() -> void:
	super._init()
	screen_id = &"opening"


func _build() -> void:
	var black: ColorRect = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(black)
	var margins: MarginContainer = UiKit.margins(UiPageScreen.SIDE_MARGIN, UiPageScreen.EDGE_MARGIN)
	content.add_child(margins)
	var column: VBoxContainer = UiKit.column(GAP)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	margins.add_child(column)
	for index: int in Content.tuning(&"opening").integer("lines"):
		var line: Label = UiKit.label(KEY % (index + 1), &"StrongLabel")
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = WIDTH
		line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		line.add_theme_font_size_override(&"font_size", FONT_SIZE)
		line.modulate.a = 0.0
		column.add_child(line)
		_lines.append(line)
	_next = UiKit.button("opening.next", _step, UiKit.LIST_BUTTON)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_next)


func _process(delta: float) -> void:
	super(delta)
	var tuning: TuningTable = Content.tuning(&"opening")
	for index: int in _shown:
		var line: Label = _lines[index]
		line.modulate.a = move_toward(line.modulate.a, 1.0, delta / tuning.number("fade_seconds"))
	_until_next -= delta
	if _until_next <= 0.0 and _shown < _lines.size():
		_show_next()


func _show_next() -> void:
	if _shown == _lines.size():
		return
	_until_next = NpcRadio.reading_seconds(StringName(KEY % (_shown + 1)))
	_shown += 1
	if _shown == _lines.size():
		_next.text = "opening.begin"


func _step() -> void:
	if _shown < _lines.size():
		_show_next()
	else:
		_back()


## Going on is the only way out: the choices are made.
func _back() -> void:
	if not _is_over:
		_is_over = true
		finished.emit()
