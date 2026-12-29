class_name UnlocksScreen
extends UiScreen
## What an escape has opened for the next run. Shown once for each thing.

const WIDTH: float = 900.0

var _is_first: bool = false
var _mementos: Array[StringName] = []


static func create(is_first: bool, mementos: Array[StringName]) -> UnlocksScreen:
	var screen: UnlocksScreen = UnlocksScreen.new()
	screen.screen_id = &"unlocks"
	screen._is_first = is_first
	screen._mementos = mementos
	return screen


func _build() -> void:
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(centre)
	var column: VBoxContainer = UiKit.column(14)
	column.custom_minimum_size.x = WIDTH
	centre.add_child(column)
	column.add_child(UiKit.label("unlocks.title", UiKit.HEADING))
	if _is_first:
		_add(column, Localization.text(&"ways_out.title"), Localization.text(&"unlocks.ways_out"))
	for id: StringName in _mementos:
		var item: String = Localization.text(MementoOptions.item_name(id))
		_add(column, item, Localization.text(&"unlocks.memento"))
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 24.0
	column.add_child(gap)
	var leave: Button = UiKit.button("escape.ending.menu", close, UiKit.LIST_BUTTON)
	leave.alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(leave)


func _add(column: VBoxContainer, title: String, about: String) -> void:
	column.add_child(UiKit.plain_label(title, UiKit.SECTION))
	var text: Label = UiKit.plain_label(about)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
