class_name UiSlotsScreen
extends UiPageScreen
## The three runs a player can have. Picks one to start over in, or one to load from.

const MAIN_MENU_WIDTH: float = 860.0

var _for_new_game: bool = false
var _list: VBoxContainer = null


static func create(for_new_game: bool) -> UiSlotsScreen:
	var screen: UiSlotsScreen = UiSlotsScreen.new()
	screen._for_new_game = for_new_game
	screen.screen_id = &"new_game" if for_new_game else &"load_game"
	screen.title_key = &"ui.menu.new_game" if for_new_game else &"ui.menu.load_game"
	return screen


func _body() -> Control:
	_list = UiKit.column(8)
	_list.custom_minimum_size.x = MAIN_MENU_WIDTH
	_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_fill()
	if not _for_new_game:
		return _list
	var rows: VBoxContainer = UiKit.column(24)
	rows.add_child(_list)
	Extensions.attach(&"new_game_options", rows)
	return rows


func _resumed() -> void:
	_fill()


func _fill() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for index: int in UiRun.SLOTS.size():
		var slot: StringName = UiRun.SLOTS[index]
		var saves: Array = UiRun.saves_of(slot)
		var title: String = Localization.text(&"ui.saves.slot", {"number": index + 1})
		var detail: String = Localization.text(&"ui.saves.empty")
		if not saves.is_empty():
			var newest: Object = saves[0]
			detail = "%s   %s" % [UiRun.when(newest), UiRun.playtime(newest)]
		var button: Button = save_button(title, detail, _pick.bind(slot))
		button.disabled = saves.is_empty() and not _for_new_game
		_list.add_child(button)


func _pick(slot: StringName) -> void:
	if not _for_new_game:
		push(UiSavesScreen.create(slot))
	elif UiRun.saves_of(slot).is_empty():
		UiRun.new_game(slot)
	else:
		var question: UiConfirm = UiConfirm.create(
			&"ui.saves.replace", &"ui.saves.replace_text", &"ui.saves.replace_action"
		)
		question.confirmed.connect(UiRun.new_game.bind(slot))
		push(question)


## A wide button with a title on the left and details on the right.
static func save_button(title: String, detail: String, action: Callable) -> Button:
	var button: Button = UiKit.button(title, action, UiKit.LIST_BUTTON)
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var label: Label = UiKit.plain_label(detail, UiKit.CAPTION)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_right = -20.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(label)
	return button
