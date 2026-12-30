class_name UiPrompt
extends HBoxContainer
## A button glyph with what it does, such as "A  Select". On a touch screen it is a button to
## tap, except during play, where the page shows the buttons of a gamepad.

## The controls that lead back from where the player is. While one is in view, the page of the
## browser version hides its own button for it.
const WAY_BACK: StringName = &"ui_way_back"
const GAP: int = 10
const PADDING: Vector2 = Vector2(14.0, 8.0)
## The page draws no shoulder buttons in menus, so these keep their picture beside the word.
const KEEPS_GLYPH: Array[StringName] = [&"ui_tab_previous", &"ui_tab_next"]

var glyph: UiGlyph = null
var label: Label = null
## A finger needs no word for choosing what it touches.
var is_for_choosing: bool = false


static func create(action: StringName, text_key: StringName) -> UiPrompt:
	var prompt: UiPrompt = UiPrompt.new()
	prompt.glyph.action = action
	prompt.label.text = text_key
	if action == &"ui_cancel":
		prompt.add_to_group(WAY_BACK)
	return prompt


## The usual line at the bottom of a screen.
static func footer(with_back: bool = true) -> HBoxContainer:
	var line: HBoxContainer = UiKit.row(36)
	var choose: UiPrompt = create(&"ui_accept", &"ui.prompt.select")
	choose.is_for_choosing = true
	line.add_child(choose)
	if with_back:
		line.add_child(create(&"ui_cancel", &"ui.prompt.back"))
	return line


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	glyph = UiGlyph.new()
	label = UiKit.label("")
	add_child(glyph)
	add_child(label)


func _ready() -> void:
	UiService.current().input_changed.connect(_fit_touch)
	Events.app.flow_changed.connect(func(_from: StringName, _to: StringName) -> void: _fit_touch())
	_fit_touch()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		UiService.tap(glyph.action)


func _draw() -> void:
	if mouse_filter == Control.MOUSE_FILTER_STOP and not glyph.visible:
		var plate: StyleBox = get_theme_stylebox(&"normal", &"Button")
		draw_style_box(plate, Rect2(-PADDING, size + PADDING * 2.0))


## Also what lies under the plate around it belongs to the button.
func _has_point(point: Vector2) -> bool:
	return Rect2(-PADDING, size + PADDING * 2.0).has_point(point)


func _fit_touch() -> void:
	var can_tap: bool = UiService.is_touch and GameFlow.state != GameFlow.State.PLAYING
	mouse_filter = Control.MOUSE_FILTER_STOP if can_tap else Control.MOUSE_FILTER_IGNORE
	glyph.visible = not can_tap or glyph.action in KEEPS_GLYPH
	if is_for_choosing:
		visible = not can_tap
	queue_redraw()
