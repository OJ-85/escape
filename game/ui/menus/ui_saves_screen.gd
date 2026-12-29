class_name UiSavesScreen
extends UiPageScreen
## The saves of one run, newest first, and a way to delete the run.

var _slot: StringName = &""


static func create(slot: StringName) -> UiSavesScreen:
	var screen: UiSavesScreen = UiSavesScreen.new()
	screen._slot = slot
	screen.screen_id = &"saves"
	screen.title_key = &"ui.menu.load_game"
	return screen


func _body() -> Control:
	var rows: VBoxContainer = UiKit.column(8)
	for save: Object in UiRun.saves_of(_slot):
		var kind: String = Localization.text(StringName("ui.saves.%s" % save.get(&"kind")))
		var detail: String = "%s   %s" % [UiRun.when(save), UiRun.playtime(save)]
		var damaged: bool = save.get(&"damaged") as bool
		if damaged:
			detail = Localization.text(&"ui.saves.damaged")
		var id: StringName = StringName(str(save.get(&"id")))
		var button: Button = UiSlotsScreen.save_button(kind, detail, UiRun.load_save.bind(id))
		button.disabled = damaged
		rows.add_child(button)
	rows.add_child(UiKit.button("ui.saves.delete", _ask_delete, UiKit.LIST_BUTTON))
	(rows.get_child(-1) as Button).alignment = HORIZONTAL_ALIGNMENT_LEFT
	return scroll_list(rows)


func _ask_delete() -> void:
	var question: UiConfirm = UiConfirm.create(
		&"ui.saves.delete", &"ui.saves.delete_text", &"ui.saves.delete_action"
	)
	question.confirmed.connect(_delete)
	push(question)


func _delete() -> void:
	UiRun.delete_run(_slot)
	close()
