class_name UiChoice
extends Button
## Picks one of a few options with left and right, or steps through them when pressed.
## Works the same with every device and needs no popup.

signal chosen(value: Variant)

const ARROW_WIDTH: float = 9.0
const MINIMUM_WIDTH: float = 320.0

var _values: Array = []
var _text_keys: Array[StringName] = []
var _index: int = 0


static func create(values: Array, text_keys: Array[StringName], current: Variant) -> UiChoice:
	var choice: UiChoice = UiChoice.new()
	choice._values = values
	choice._text_keys = text_keys
	choice.show_value(current)
	return choice


func _init() -> void:
	theme_type_variation = &"ValueButton"
	custom_minimum_size.x = MINIMUM_WIDTH
	pressed.connect(_step.bind(1, true))
	UiKit.focus_on_hover(self)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Shows a value without announcing it.
func show_value(value: Variant) -> void:
	_index = maxi(_values.find(value), 0)
	text = _text_keys[_index]
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	for action: StringName in [&"ui_left", &"ui_right"]:
		if event.is_action(action):
			accept_event()
			if UiKit.is_pressed_once(event, action):
				_step(1 if action == &"ui_right" else -1, false)


func _step(by: int, around: bool) -> void:
	var next: int = _index + by
	next = posmod(next, _values.size()) if around else clampi(next, 0, _values.size() - 1)
	if next == _index:
		return
	show_value(_values[next])
	Services.audio.play_ui(UiKit.SOUND_ACCEPT)
	chosen.emit(_values[next])


func _draw() -> void:
	var colour: Color = get_theme_color(&"accent" if has_focus() else &"muted", &"Palette")
	var middle: float = size.y / 2.0
	for way: int in [-1, 1]:
		var last: bool = _index == (0 if way < 0 else _values.size() - 1)
		var tip: float = ARROW_WIDTH if way < 0 else size.x - ARROW_WIDTH
		var base: float = tip - way * ARROW_WIDTH
		var points: PackedVector2Array = [
			Vector2(tip, middle),
			Vector2(base, middle - ARROW_WIDTH * 0.8),
			Vector2(base, middle + ARROW_WIDTH * 0.8),
		]
		draw_colored_polygon(points, Color(colour, 0.25 if last else 1.0))
