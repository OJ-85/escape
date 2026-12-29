class_name FlowScreen
extends Control
## A dark full-screen page with a title and a column of buttons, for the plain default screens.

const BACKGROUND: Color = Color(0.03, 0.033, 0.036)
const TITLE_SIZE: int = 72
const TEXT_SIZE: int = 26
const COLUMN_WIDTH: float = 560.0
const GAP: int = 14

var _column: VBoxContainer = VBoxContainer.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func build(title_key: StringName, opacity: float = 1.0) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.color = Color(BACKGROUND, opacity)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_column.custom_minimum_size.x = COLUMN_WIDTH
	_column.add_theme_constant_override(&"separation", GAP)
	centre.add_child(_column)
	add_line(title_key, TITLE_SIZE)


func add_line(text: String, font_size: int = TEXT_SIZE) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	_column.add_child(label)
	return label


## The first button that can be used gets the focus.
func add_button(text: String, action: Callable, enabled: bool = true) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	button.pressed.connect(action)
	_column.add_child(button)
	if enabled and get_viewport().gui_get_focus_owner() == null:
		button.grab_focus()
	return button


func flow() -> FlowService:
	return Services.other(&"flow") as FlowService
