extends RefCounted
## Console commands for moving through the game without its menus.


func _init() -> void:
	Debug.register(&"newgame", "newgame [slot 1-3] [seed]", "Start a run in a slot", _new_game)
	Debug.register(&"saves", "saves", "List every save", _saves)
	Debug.register(&"autosave", "autosave", "Write the autosave now", _autosave)
	Debug.register(&"menu", "menu", "Save and go to the main menu", _menu)
	Debug.register(&"ending", "ending <id>", "End the run", _ending)


func _new_game(words: PackedStringArray) -> String:
	var index: int = clampi(words[0].to_int(), 1, 3) if words.size() > 0 else 1
	var text: String = words[1] if words.size() > 1 else str(FlowService.random_seed())
	var run_seed: int = FlowService.seed_from_text(text)
	_flow().new_game(SaveFiles.RUN_SLOTS[index - 1], run_seed)
	return "Starting a run in slot %d with seed %d" % [index, run_seed]


func _saves(_words: PackedStringArray) -> String:
	var files: SaveFiles = Services.save as SaveFiles
	var lines: PackedStringArray = []
	for id: StringName in files.slots():
		var info: SaveInfo = files.info(id)
		lines.append("%s: %s" % [id, "damaged" if info.damaged else "day %d" % info.day])
	return "\n".join(lines) if not lines.is_empty() else "No saves"


func _autosave(_words: PackedStringArray) -> String:
	return "Saved" if _flow().autosave.save_now() else "No run to save"


func _menu(_words: PackedStringArray) -> String:
	_flow().open_menu()
	return "Opening the menu"


func _ending(words: PackedStringArray) -> String:
	if words.is_empty():
		return "Needs an ending ID"
	Events.progress.ending_reached.emit(StringName(words[0]))
	return "Ending %s" % words[0]


func _flow() -> FlowService:
	return Services.other(&"flow") as FlowService
