class_name UiConfirm
extends UiScreen
## Asks before something that cannot be taken back. The safe answer has the focus.

signal confirmed

const WIDTH: float = 720.0

var _title_key: StringName = &""
var _text_key: StringName = &""
var _action_key: StringName = &""
var _cancel: Button = null


## Without an action it is a plain message with one button.
static func create(
	title_key: StringName, text_key: StringName, action_key: StringName = &""
) -> UiConfirm:
	var screen: UiConfirm = UiConfirm.new()
	screen.screen_id = &"confirm"
	screen._title_key = title_key
	screen._text_key = text_key
	screen._action_key = action_key
	return screen


func _build() -> void:
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(centre)
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"DialogPanel"
	panel.custom_minimum_size.x = WIDTH
	centre.add_child(panel)
	var column: VBoxContainer = UiKit.column(20)
	panel.add_child(column)
	column.add_child(UiKit.label(_title_key, UiKit.HEADING))
	var text: Label = UiKit.label(_text_key)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	var buttons: VBoxContainer = UiKit.column(4)
	column.add_child(buttons)
	if _action_key != &"":
		buttons.add_child(UiKit.button(_action_key, _confirm, UiKit.LIST_BUTTON))
	var cancel_key: String = "ui.cancel" if _action_key != &"" else "ui.close"
	_cancel = UiKit.button(cancel_key, close, UiKit.LIST_BUTTON)
	buttons.add_child(_cancel)


func _first_focus() -> Control:
	return _cancel


func _confirm() -> void:
	close()
	confirmed.emit()
