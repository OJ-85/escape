class_name SaveFiles
extends SaveService
## The save service of the real game: files in user://saves. See docs/features/saves.md.
##
## A run lives in one of three slots. Beside its manual save, a slot has an autosave and
## keepsakes, which are older saves that are never overwritten.

## A save could not be read and an older copy was used instead.
signal recovered(slot: StringName)
signal deleted(slot: StringName)

enum Problem { NONE, MISSING, DAMAGED, NEWER }

const RUN_SLOTS: Array[StringName] = [&"slot_1", &"slot_2", &"slot_3"]
const AUTOSAVE_SUFFIX: String = ".auto"
const KEEPSAKE_SUFFIX: String = ".keep_"

## Tests change it.
var folder: String = "user://saves"
var playtime_seconds: float = 0.0
var migrations: SaveMigrations = SaveMigrations.new(Extensions.entries(SaveMigrations.SLOT))

## Loaded sections whose system has not started yet, by section ID.
var _waiting: Dictionary[StringName, Dictionary] = {}
## Changes with everything that makes a save that is still being written out of date.
var _turn: int = 0


func _ready() -> void:
	register_section(&"run", _save_run, _load_run)


func _process(delta: float) -> void:
	if GameFlow.state == GameFlow.State.PLAYING:
		playtime_seconds += delta


# --- Runs


static func autosave_of(slot: StringName) -> StringName:
	return StringName(slot + AUTOSAVE_SUFFIX)


static func keepsake_of(slot: StringName, day: int) -> StringName:
	return StringName("%s%s%04d" % [slot, KEEPSAKE_SUFFIX, day])


## The run slot that a save belongs to.
static func run_of(id: StringName) -> StringName:
	return StringName(String(id).get_slice(".", 0))


static func kind_of(id: StringName) -> StringName:
	if String(id).ends_with(AUTOSAVE_SUFFIX):
		return SaveInfo.AUTOSAVE
	return SaveInfo.KEEPSAKE if String(id).contains(KEEPSAKE_SUFFIX) else SaveInfo.MANUAL


## Every save of a run, newest first and damaged ones last.
func saves_of(run: StringName) -> Array[SaveInfo]:
	var result: Array[SaveInfo] = []
	for id: StringName in slots():
		if run_of(id) == run:
			result.append(info(id))
	result.sort_custom(_is_newer)
	return result


## The save that "continue" opens, or null.
func latest() -> SaveInfo:
	var result: SaveInfo = null
	for run: StringName in RUN_SLOTS:
		for save: SaveInfo in saves_of(run):
			if not save.damaged and (result == null or _is_newer(save, result)):
				result = save
	return result


## Deletes every save of a run. `kept` is the first save of the run that takes its place.
func delete_run(run: StringName, kept: StringName = &"") -> void:
	for id: StringName in slots():
		if run_of(id) == run and id != kept:
			delete_slot(id)
	if kept != &"":
		# Its older copy is still from the run before.
		SaveFile.delete_backup(_path(kept))


## Null when there is no such save.
func info(id: StringName) -> SaveInfo:
	if not has_slot(id):
		return null
	var file: SaveFile = SaveFile.read(_path(id))
	var result: SaveInfo = SaveInfo.from_dict(id, file.facts() if file != null else {})
	result.damaged = file == null
	return result


## Why a save cannot be loaded, so that a menu can say so before the current game is closed.
func problem_with(id: StringName) -> Problem:
	if not has_slot(id):
		return Problem.MISSING
	var data: Dictionary = _read_data(id)
	if data.is_empty():
		return Problem.DAMAGED
	return Problem.NEWER if migrations.is_newer(data) else Problem.NONE


## Keeps the newest keepsakes of a run and deletes the others.
func trim_keepsakes(run: StringName, keep: int) -> void:
	var ids: Array[StringName] = []
	for id: StringName in slots():
		if run_of(id) == run and kind_of(id) == SaveInfo.KEEPSAKE:
			ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) > String(b))
	for id: StringName in ids.slice(keep):
		delete_slot(id)


## Call once a world has been built after `load_game`. Creates what was made during play,
## such as dropped items, because nothing in the new world knows about it.
func respawn_missing(world: WorldRoot) -> void:
	var live: Dictionary[StringName, bool] = {}
	for node: Node in get_tree().get_nodes_in_group(Groups.SAVEABLE):
		live[(node as Saveable).save_id] = true
	for id: StringName in _records.keys():
		if not live.has(id) and _records[id].has("scene"):
			_respawn(world, id, _records[id])


## The whole file of a save as text, or empty.
func export_text(id: StringName) -> String:
	return SaveFile.export_text(_path(id))


## Puts such a text back as a save. Returns false, and changes nothing, if it is damaged.
func import_text(id: StringName, text: String) -> bool:
	return SaveFile.import_text(_path(id), text)


## Lets a change of the game's maps rewrite the run between `load_game` and building the world.
## `editor` gets the records by save ID, and the sections of systems that have not started.
func edit_loaded(editor: Callable) -> void:
	editor.call(_records, _waiting)


# --- SaveService


## A world system that starts after a save was loaded gets its section here.
func register_section(id: StringName, saver: Callable, loader: Callable) -> void:
	super(id, saver, loader)
	if _waiting.has(id):
		var state: Dictionary = _waiting[id]
		_waiting.erase(id)
		loader.call(state)


func save_game(slot: StringName) -> bool:
	_turn += 1
	return super(slot)


## Like `save_game`, but spread over three frames, because a grown run takes longer to write than
## one frame lasts. ERR_SKIP when the run was saved, left or replaced in the meantime.
func save_over_frames(slot: StringName) -> Error:
	_turn += 1
	var turn: int = _turn
	# A copy, because the world goes on changing its records.
	var data: Dictionary = capture().duplicate(true)
	await get_tree().process_frame
	if turn != _turn:
		return ERR_SKIP
	var text: String = JSON.stringify(data)
	await get_tree().process_frame
	if turn != _turn:
		return ERR_SKIP
	if not _write_slot(slot, text):
		return ERR_CANT_CREATE
	saved.emit(slot)
	return OK


func reset() -> void:
	_turn += 1
	super()
	_waiting.clear()
	playtime_seconds = 0.0


func load_game(slot: StringName) -> bool:
	if problem_with(slot) != Problem.NONE:
		return false
	var data: Dictionary = _read_data(slot)
	migrations.apply(data)
	_turn += 1
	restore(data)
	loaded.emit(slot)
	if not SaveFile.is_intact(_path(slot)):
		recovered.emit(slot)
	return true


func slots() -> Array[StringName]:
	var found: Dictionary[StringName, bool] = {}
	if DirAccess.dir_exists_absolute(folder):
		for file: String in DirAccess.get_files_at(folder):
			if file.contains(SaveFile.EXTENSION):
				found[StringName(file.get_slice(SaveFile.EXTENSION, 0))] = true
	return found.keys()


func has_slot(slot: StringName) -> bool:
	return SaveFile.exists(_path(slot))


func delete_slot(slot: StringName) -> void:
	_turn += 1
	SaveFile.delete(_path(slot))
	deleted.emit(slot)


func capture() -> Dictionary:
	_forget_stopped_systems()
	var data: Dictionary = super()
	# A system that is missing now, such as one from a removed feature, keeps its state.
	for id: StringName in _waiting:
		data["sections"][String(id)] = _waiting[id]
	data["version"] = SaveMigrations.VERSION
	data["migrations"] = migrations.ids()
	return data


func restore(data: Dictionary) -> void:
	_forget_stopped_systems()
	super(data)
	var sections: Dictionary = data["sections"]
	for id: String in sections:
		if not _sections.has(StringName(id)):
			_waiting[StringName(id)] = sections[id]


func _write_slot(slot: StringName, text: String) -> bool:
	if not String(slot).is_valid_filename():
		push_error("%s cannot be the name of a save" % slot)
		return false
	var facts: Dictionary = {
		"day": GameClock.day(),
		"hour": GameClock.hour(),
		"seed": str(Rng.run_seed),
		"playtime_seconds": playtime_seconds,
		"saved_at": Time.get_unix_time_from_system(),
	}
	return SaveFile.write(_path(slot), facts, text)


func _read_slot(slot: StringName) -> String:
	var file: SaveFile = SaveFile.read(_path(slot))
	return file.content if file != null else ""


## Empty when the save cannot be used.
func _read_data(slot: StringName) -> Dictionary:
	var json: JSON = JSON.new()
	if json.parse(_read_slot(slot)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	return data if data.has_all(["version", "sections", "records", "destroyed"]) else {}


## World systems are freed with their world, and their callables with them.
func _forget_stopped_systems() -> void:
	for id: StringName in _sections.keys():
		if not (_sections[id]["save"] as Callable).is_valid():
			_sections.erase(id)


func _path(slot: StringName) -> String:
	return folder.path_join(slot + SaveFile.EXTENSION)


func _save_run() -> Dictionary:
	return {"playtime_seconds": playtime_seconds}


func _load_run(state: Dictionary) -> void:
	playtime_seconds = state["playtime_seconds"] as float


func _is_newer(a: SaveInfo, b: SaveInfo) -> bool:
	if a.damaged != b.damaged:
		return b.damaged
	return a.saved_at > b.saved_at
