class_name SaveService
extends Node
## Keeps the state of the world and writes it to slots. See docs/contracts/saves.md.
##
## This base keeps slots in memory. The saves feature replaces the `_write_slot`,
## `_read_slot`, `delete_slot` and `slots` methods with files.

signal saved(slot: StringName)
signal loaded(slot: StringName)

const VERSION: int = 1

## Records of every Saveable that has been in play, by save ID.
var _records: Dictionary[StringName, Dictionary] = {}
var _destroyed: Dictionary[StringName, bool] = {}
var _sections: Dictionary[StringName, Dictionary] = {}
var _memory: Dictionary[StringName, String] = {}

# --- State that is not a node in the world


## Adds a system's own state, such as quests. `loader` is called with what `saver` returned.
func register_section(id: StringName, saver: Callable, loader: Callable) -> void:
	_sections[id] = {"save": saver, "load": loader}


# --- Used by Saveable


func has_state(id: StringName) -> bool:
	return _records.has(id)


func get_state(id: StringName) -> Dictionary:
	return _records.get(id, {})


func store_state(id: StringName, record: Dictionary) -> void:
	_records[id] = record


func mark_destroyed(id: StringName) -> void:
	_records.erase(id)
	_destroyed[id] = true


func is_destroyed(id: StringName) -> bool:
	return _destroyed.has(id)


# --- Slots


## Forgets the current run. Call for a new game and before every test that uses Saveable.
func reset() -> void:
	_records.clear()
	_destroyed.clear()


func save_game(slot: StringName) -> bool:
	if not _write_slot(slot, JSON.stringify(capture())):
		return false
	saved.emit(slot)
	return true


## Restores a slot into the world that is in play now.
func load_game(slot: StringName) -> bool:
	if not has_slot(slot):
		return false
	var parsed: Variant = JSON.parse_string(_read_slot(slot))
	if not parsed is Dictionary:
		return false
	restore(parsed as Dictionary)
	loaded.emit(slot)
	return true


func has_slot(slot: StringName) -> bool:
	return slot in slots()


func slots() -> Array[StringName]:
	return _memory.keys()


func delete_slot(slot: StringName) -> void:
	_memory.erase(slot)


# --- The whole game as one JSON-safe dictionary


func capture() -> Dictionary:
	for node: Node in get_tree().get_nodes_in_group(Groups.SAVEABLE):
		var saveable: Saveable = node as Saveable
		if not is_destroyed(saveable.save_id):
			store_state(saveable.save_id, saveable.capture())
	var sections: Dictionary = {}
	for id: StringName in _sections:
		sections[String(id)] = (_sections[id]["save"] as Callable).call()
	var records: Dictionary = {}
	for id: StringName in _records:
		records[String(id)] = _records[id].duplicate(true)
	return {
		"version": VERSION,
		"sections": sections,
		"records": records,
		"destroyed": _destroyed.keys().map(func(id: StringName) -> String: return String(id)),
	}


func restore(data: Dictionary) -> void:
	reset()
	for id: String in data["destroyed"]:
		_destroyed[StringName(id)] = true
	var records: Dictionary = data["records"]
	for id: String in records:
		_records[StringName(id)] = records[id]
	var sections: Dictionary = data["sections"]
	for id: String in sections:
		if _sections.has(StringName(id)):
			(_sections[StringName(id)]["load"] as Callable).call(sections[id])
	_apply_to_live_nodes()


func _apply_to_live_nodes() -> void:
	var live: Dictionary[StringName, bool] = {}
	for node: Node in get_tree().get_nodes_in_group(Groups.SAVEABLE):
		var saveable: Saveable = node as Saveable
		live[saveable.save_id] = true
		if has_state(saveable.save_id):
			saveable.apply(get_state(saveable.save_id))
		elif is_destroyed(saveable.save_id) or saveable.respawn_scene != "":
			# Destroyed before the save, or created after it.
			mark_destroyed(saveable.save_id)
			saveable.get_parent().queue_free()
	var world: WorldRoot = WorldRoot.current(get_tree())
	if world == null:
		return
	for id: StringName in _records.keys():
		if not live.has(id) and _records[id].has("scene"):
			_respawn(world, id, _records[id])


## Creates an entity that was made during play and is missing from the world.
func _respawn(world: WorldRoot, id: StringName, record: Dictionary) -> void:
	var scene: PackedScene = load(record["scene"] as String) as PackedScene
	var entity: Node2D = scene.instantiate() as Node2D
	for node: Node in entity.find_children("*", "Saveable", true, false):
		var saveable: Saveable = node as Saveable
		saveable.save_id = id
		# Often set in code on the first copy, and without it the next save forgets the entity.
		saveable.respawn_scene = record["scene"]
	var at: Array = record["position"]
	var level: Layers.Level = int(record["level"] as float) as Layers.Level
	world.spawn(entity, Vector2(at[0] as float, at[1] as float), level)


# --- Storage, replaced by the saves feature


func _write_slot(slot: StringName, text: String) -> bool:
	_memory[slot] = text
	return true


func _read_slot(slot: StringName) -> String:
	return _memory.get(slot, "")
