class_name FlowBrowserSaves
extends Node
## Saves in the browser version. The browser stores files some time after the game has written
## them, and never while the page closes. So the page also keeps a copy of the newest save, at
## once, and the game takes it back at the next start. See docs/features/web.md.

var _window: JavaScriptObject = null
## The page calls it, and nothing else holds on to it.
var _leaving: JavaScriptObject = null


func _ready() -> void:
	_window = JavaScriptBridge.get_interface("window")
	var saves: SaveFiles = Services.save as SaveFiles
	var kept: String = str(_window.call(&"escapeKept"))
	if kept != "":
		var copy: Dictionary = JSON.parse_string(kept)
		take_back(saves, StringName(copy["id"] as String), copy["text"] as String)
	var file: String = str(_window.call(&"escapeChosen"))
	if file != "":
		# The menu that shows it is not open yet.
		_say.call_deferred(add_file(saves, file))
	saves.saved.connect(_keep)
	saves.deleted.connect(func(id: StringName) -> void: _window.call(&"escapeForget", String(id)))
	_leaving = JavaScriptBridge.create_callback(_on_leaving)
	_window.set(&"escapeLeaving", _leaving)


## Writes the copy of the page as a file, unless the file is just as new. Returns whether it did.
static func take_back(saves: SaveFiles, id: StringName, text: String) -> bool:
	var facts: Dictionary = SaveFile.facts_in(text)
	if facts.is_empty() or not SaveFiles.run_of(id) in SaveFiles.RUN_SLOTS:
		return false
	var there: SaveInfo = saves.info(id)
	if there != null and not there.damaged and there.saved_at >= (facts["saved_at"] as float):
		return false
	return saves.import_text(id, text)


## Puts a file that the player has chosen into a free run. Returns what to tell them.
static func add_file(saves: SaveFiles, text: String) -> StringName:
	for run: StringName in SaveFiles.RUN_SLOTS:
		if saves.saves_of(run).is_empty():
			var works: bool = saves.import_text(run, text)
			return &"flow.load.imported" if works else &"flow.load.import_damaged"
	return &"flow.load.import_full"


func _say(text_key: StringName) -> void:
	await get_tree().create_timer(1.0).timeout
	Events.ui.toast_requested.emit(text_key, {})


func _keep(id: StringName) -> void:
	if SaveFiles.run_of(id) in SaveFiles.RUN_SLOTS:
		var text: String = (Services.save as SaveFiles).export_text(id)
		_window.call(&"escapeKeep", String(id), text)


## The page is hidden or closed. There may be no other frame after this.
func _on_leaving(_arguments: Array) -> void:
	(Services.other(&"flow") as FlowService).autosave.save_now()
