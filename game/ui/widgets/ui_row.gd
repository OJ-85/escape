class_name UiRow
extends PanelContainer
## One line of a settings page: a name on the left and controls on the right. The line lights
## up while one of its controls has the focus.

## One of its controls got the focus.
signal focused

const GAP: int = 16
const HEIGHT: float = 58.0
const LABEL_WIDTH: float = 150.0

var line: HBoxContainer = null


static func create(name_key: StringName, controls: Array[Control]) -> UiRow:
	var row: UiRow = UiRow.new()
	var label: Label = UiKit.label(name_key)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = LABEL_WIDTH
	row.line.add_child(label)
	for control: Control in controls:
		control.focus_entered.connect(row._show_focus.bind(true))
		control.focus_exited.connect(row._show_focus.bind(false))
		row.line.add_child(control)
	return row


func _init() -> void:
	custom_minimum_size.y = HEIGHT
	line = UiKit.row(GAP)
	add_child(line)
	_show_focus(false)


func _show_focus(has_it: bool) -> void:
	theme_type_variation = &"RowPanelFocused" if has_it else &"RowPanel"
	if has_it:
		focused.emit()
