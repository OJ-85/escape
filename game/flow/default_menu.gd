extends FlowScreen
## A plain main menu, used until a feature registers a better one as `main_menu`.


func _ready() -> void:
	build(&"flow.menu.title")
	add_button(&"flow.menu.continue", _continue, flow().can_continue())
	var saves: SaveFiles = Services.save as SaveFiles
	for index: int in SaveFiles.RUN_SLOTS.size():
		var slot: StringName = SaveFiles.RUN_SLOTS[index]
		var found: Array[SaveInfo] = saves.saves_of(slot)
		if found.is_empty():
			var empty: String = Localization.text(&"flow.menu.slot_empty", {"slot": index + 1})
			add_button(empty, _start.bind(slot))
			continue
		var newest: SaveInfo = found[0]
		var key: StringName = &"flow.menu.slot_damaged" if newest.damaged else &"flow.menu.slot"
		var params: Dictionary = {
			"slot": index + 1,
			"day": newest.day,
			"time": "%02d:%02d" % [floori(newest.hour), floori(fposmod(newest.hour, 1.0) * 60.0)],
		}
		add_button(Localization.text(key, params), _load.bind(newest.id), not newest.damaged)
	add_button(&"flow.menu.quit", _quit)


func _continue() -> void:
	flow().continue_game()


func _start(slot: StringName) -> void:
	flow().new_game(slot)


func _load(id: StringName) -> void:
	flow().load_save(id)


func _quit() -> void:
	flow().quit_game()
