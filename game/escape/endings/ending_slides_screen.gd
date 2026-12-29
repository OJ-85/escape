class_name EndingSlidesScreen
extends UiScreen
## Turns the pages of an epilogue. Every page waits for the player, and going back skips
## what is left.

signal turned(slide: EndingSlide)

const REVEAL: StringName = &"setting.accessibility.text_reveal"
const TEXT_SIZE: StringName = &"setting.accessibility.subtitle_size"
const WIDTH: float = 1100.0
const TEXT_HEIGHT: float = 180.0
const BOTTOM_MARGIN: float = 70.0
## Larger than subtitles, because there is nothing else to look at.
const LARGER: int = 8

var _slides: Array[EndingSlide] = []
var _index: int = 0
var _text: Label = null
var _revealed: float = 0.0
## The press that ended the run must not also turn a page.
var _ready_for_input: bool = false


static func create(pages: Array[EndingSlide]) -> EndingSlidesScreen:
	var screen: EndingSlidesScreen = EndingSlidesScreen.new()
	screen.screen_id = &"ending_slides"
	screen._slides = pages
	return screen


func is_revealed() -> bool:
	return _text.visible_characters < 0


func current_slide() -> EndingSlide:
	return _slides[_index]


func reveal_now() -> void:
	_text.visible_characters = -1


## Shows the whole text first, and turns the page with the next press.
func proceed() -> void:
	if not _ready_for_input:
		return
	if not is_revealed():
		reveal_now()
	elif _index + 1 < _slides.size():
		_index += 1
		_show()
	else:
		close()


func _build() -> void:
	var column: VBoxContainer = UiKit.column(18)
	column.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_top = -BOTTOM_MARGIN
	column.offset_bottom = -BOTTOM_MARGIN
	content.add_child(column)
	_text = UiKit.label("")
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(WIDTH, TEXT_HEIGHT)
	var size_name: String = Settings.value(TEXT_SIZE) as String
	var font_size: int = Content.tuning(&"ui").integer("subtitles.size." + size_name)
	_text.add_theme_font_size_override(&"font_size", font_size + LARGER)
	column.add_child(_text)
	var line: HBoxContainer = UiKit.row(36)
	column.add_child(line)
	line.add_child(UiKit.button("escape.ending.next", proceed))
	line.add_child(UiPrompt.create(&"ui_cancel", &"escape.ending.skip"))
	# The view of the first page stands already.
	_show_text()


func _process(delta: float) -> void:
	if not _ready_for_input:
		_ready_for_input = not (
			Input.is_action_pressed(&"interact") or Input.is_action_pressed(&"ui_accept")
		)
	if not is_revealed():
		_revealed += delta * Content.tuning(&"escape").number("slides.characters_per_second")
		var is_all: bool = _revealed >= _text.get_total_character_count()
		_text.visible_characters = -1 if is_all else int(_revealed)
	super(delta)


func _show() -> void:
	_show_text()
	turned.emit(current_slide())


func _show_text() -> void:
	_text.text = current_slide().text_key
	_revealed = 0.0
	_text.visible_characters = 0 if Settings.is_on(REVEAL) else -1
