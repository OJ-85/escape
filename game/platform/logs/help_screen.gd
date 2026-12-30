class_name HelpScreen
extends UiPageScreen
## Where the logs and the saves are, for whoever has a problem to report. In the main menu.

const TEXT_WIDTH: float = 900.0

## Screenshots show the same folder on every computer.
var place: String = ProjectSettings.globalize_path(GameLogs.folder())
var crashed_log: String = GameLogs.previous() if CrashWatch.current().has_crashed else ""

var _copy: Button = null


func _init() -> void:
	super()
	screen_id = &"help"
	title_key = &"help.title"


## The browser has no folders to open.
func is_available() -> bool:
	return GameLogs.are_there()


func _body() -> Control:
	var column_of_help: VBoxContainer = UiKit.column(GAP)
	column_of_help.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column_of_help.add_child(_text(Localization.text(&"help.about")))
	if crashed_log != "":
		var facts: Dictionary = {"file": crashed_log}
		column_of_help.add_child(_text(Localization.text(&"help.crashed", facts)))
	# In words too, because a Steam Deck in game mode opens no folders.
	column_of_help.add_child(_text(place, UiKit.CAPTION))
	var buttons: VBoxContainer = UiKit.column(2)
	column_of_help.add_child(buttons)
	_add(buttons, "help.open_logs", GameLogs.open.bind(GameLogs.folder()))
	_add(buttons, "help.open_saves", GameLogs.open.bind((Services.save as SaveFiles).folder))
	_copy = _add(buttons, "help.copy", _copy_details)
	return column_of_help


func _text(text: String, variation: StringName = &"") -> Label:
	var label: Label = UiKit.plain_label(text, variation)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = TEXT_WIDTH
	return label


func _add(to: VBoxContainer, key: String, action: Callable) -> Button:
	var button: Button = UiKit.button(key, action, UiKit.LIST_BUTTON)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	to.add_child(button)
	return button


func _copy_details() -> void:
	DisplayServer.clipboard_set(GameLogs.details())
	_copy.text = "help.copied"
