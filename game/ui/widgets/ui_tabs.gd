class_name UiTabs
extends VBoxContainer
## Pages with a row of tabs above them. The shoulder buttons or Page up and Page down switch.
## With a single page the row is hidden.

signal page_changed(index: int)

const GAP: int = 24
const BUTTON_GAP: int = 4
const GLYPH_GAP: int = 8

var current: int = -1

var _pages: Array[Control] = []
var _buttons: Array[Button] = []
## Goes on in a second line where the names of the pages are long.
var _header: HFlowContainer = null
var _body: MarginContainer = null


func _init() -> void:
	add_theme_constant_override(&"separation", GAP)
	_header = HFlowContainer.new()
	_header.add_theme_constant_override(&"h_separation", BUTTON_GAP)
	_header.add_theme_constant_override(&"v_separation", BUTTON_GAP)
	_header.add_child(_glyph(&"ui_tab_previous", &"margin_right"))
	_header.add_child(_glyph(&"ui_tab_next", &"margin_left"))
	_header.visible = false
	_body = MarginContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_header)
	add_child(_body)


func add_page(title_key: StringName, page: Control) -> void:
	var index: int = _pages.size()
	var button: Button = UiKit.button(title_key, open.bind(index), &"TabButton")
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	_header.add_child(button)
	_header.move_child(button, -2)
	_buttons.append(button)
	_pages.append(page)
	page.visible = false
	_body.add_child(page)
	_header.visible = _pages.size() > 1
	if current < 0:
		open(0)


func _glyph(action: StringName, side: StringName) -> MarginContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override(side, GLYPH_GAP)
	margin.add_child(UiGlyph.create(action))
	return margin


func page_count() -> int:
	return _pages.size()


func open(index: int) -> void:
	var changed: bool = index != current
	current = index
	for i: int in _pages.size():
		_pages[i].visible = i == index
		_buttons[i].set_pressed_no_signal(i == index)
	if not changed or not is_inside_tree():
		return
	var first: Control = UiKit.first_focus(_pages[index])
	if first != null:
		first.grab_focus()
	else:
		get_viewport().gui_release_focus()
	page_changed.emit(index)


func _input(event: InputEvent) -> void:
	if _pages.size() < 2 or not is_visible_in_tree():
		return
	for action: StringName in [&"ui_tab_previous", &"ui_tab_next"]:
		if event.is_action_pressed(action):
			var step: int = 1 if action == &"ui_tab_next" else -1
			get_viewport().set_input_as_handled()
			Services.audio.play_ui(&"sfx.ui.page")
			open(posmod(current + step, _pages.size()))
