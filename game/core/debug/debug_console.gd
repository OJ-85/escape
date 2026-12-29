class_name DebugConsole
extends PanelContainer
## The drop-down console. Developer text is not translated.

const HEIGHT_SHARE: float = 0.4

var _output: RichTextLabel = RichTextLabel.new()
var _input_line: LineEdit = LineEdit.new()
var _history: PackedStringArray = []
var _history_index: int = 0


func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = HEIGHT_SHARE
	var column: VBoxContainer = VBoxContainer.new()
	add_child(column)
	_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_output.scroll_following = true
	column.add_child(_output)
	_input_line.placeholder_text = "help"
	_input_line.keep_editing_on_text_submit = true
	_input_line.text_submitted.connect(_submit)
	_input_line.gui_input.connect(_browse_history)
	column.add_child(_input_line)


func toggle() -> void:
	visible = not visible
	if visible:
		_input_line.clear()
		_input_line.grab_focus()
	else:
		_input_line.release_focus()


func _submit(line: String) -> void:
	_input_line.clear()
	if line.strip_edges() == "":
		return
	_history.append(line)
	_history_index = _history.size()
	_output.add_text("> %s\n%s\n" % [line, Debug.execute(line)])


func _browse_history(event: InputEvent) -> void:
	var step: int = (
		int(event.is_action_pressed(&"ui_down")) - int(event.is_action_pressed(&"ui_up"))
	)
	if step == 0 or _history.is_empty():
		return
	_history_index = clampi(_history_index + step, 0, _history.size() - 1)
	_input_line.text = _history[_history_index]
	_input_line.caret_column = _input_line.text.length()
	accept_event()
