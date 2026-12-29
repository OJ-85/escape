class_name SeenRooms
extends Node
## Remembers which cells of which rooms the player has seen, so that the rest can be drawn as a
## roof. `SeenRooms.current()`. Rooms are kept by location, so moving a location in the region
## loses nothing, and a room that changes its place or size is unseen again.

const SECTION: StringName = &"seen_rooms"
## Rooms without an ID, such as those of a set piece, are remembered while they exist.
const UNNAMED: String = "#"
const SEEN: int = 255

## One byte for each cell, row by row.
var _rooms: Dictionary[String, PackedByteArray] = {}


static func current() -> SeenRooms:
	return Services.other(&"seen_rooms") as SeenRooms


## The ID of a room of a map: its marker, which names location, level and cell, and its size.
static func id_of(save_id: StringName, size: String) -> String:
	return "%s:%s" % [save_id, size]


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)
	Events.app.new_game_started.connect(func(_run_seed: int) -> void: _rooms.clear())


func sees(id: String, size: Vector2i, cell: Vector2i) -> bool:
	return _rooms.has(id) and _rooms[id][cell.y * size.x + cell.x] == SEEN


func see(id: String, size: Vector2i, cell: Vector2i) -> void:
	if not _rooms.has(id):
		var cells: PackedByteArray = []
		cells.resize(size.x * size.y)
		_rooms[id] = cells
	_rooms[id][cell.y * size.x + cell.x] = SEEN


func save_state() -> Dictionary:
	var state: Dictionary = {}
	for id: String in _rooms:
		if not id.begins_with(UNNAMED):
			state[id] = Marshalls.raw_to_base64(_packed(_rooms[id]))
	return state


func load_state(state: Dictionary) -> void:
	_rooms.clear()
	for id: String in state:
		var size: PackedStringArray = id.get_slice(":", 1).split("x")
		var cells: PackedByteArray = []
		cells.resize(size[0].to_int() * size[1].to_int())
		var bits: PackedByteArray = Marshalls.base64_to_raw(state[id] as String)
		for index: int in cells.size():
			cells[index] = SEEN if bits[index >> 3] & (1 << (index & 7)) else 0
		_rooms[id] = cells


func _packed(cells: PackedByteArray) -> PackedByteArray:
	var bits: PackedByteArray = []
	bits.resize(ceili(cells.size() / 8.0))
	for index: int in cells.size():
		if cells[index] == SEEN:
			bits[index >> 3] |= 1 << (index & 7)
	return bits
