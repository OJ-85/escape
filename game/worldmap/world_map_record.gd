class_name WorldMapRecord
extends RefCounted
## What the player knows and has written on the map of one region.

signal changed
signal written(note: Dictionary)

## The marks a note can have, in the order in which they are offered.
const STAMPS: Array[StringName] = [&"danger", &"loot", &"locked", &"safe", &"question"]
## Side of a square that is explored as a whole, in cells. Saves depend on it.
const SQUARE: int = 4

## In squares.
var size: Vector2i = Vector2i.ZERO
## Each is {cell: Vector2, stamp: StringName, text: String}.
var notes: Array[Dictionary] = []
## Locations the player has been in.
var visited: Dictionary[StringName, bool] = {}

## One byte for each square, row by row: 255 where explored, so that it can become a picture.
var _explored: PackedByteArray = []


func _init(size_cells: Vector2i) -> void:
	size = Vector2i((Vector2(size_cells) / SQUARE).ceil())
	_explored.resize(size.x * size.y)


# --- Exploring


## Marks everything within a radius of a cell as seen.
func explore(cell: Vector2, radius_cells: float) -> void:
	var middle: Vector2 = cell / SQUARE
	var radius: float = radius_cells / SQUARE
	var from: Vector2i = Vector2i((middle - Vector2.ONE * radius).floor()).max(Vector2i.ZERO)
	var to: Vector2i = Vector2i((middle + Vector2.ONE * radius).ceil()).min(size)
	var is_new: bool = false
	for y: int in range(from.y, to.y):
		for x: int in range(from.x, to.x):
			var index: int = y * size.x + x
			var is_near: bool = middle.distance_to(Vector2(x + 0.5, y + 0.5)) <= radius
			if is_near and _explored[index] == 0:
				_explored[index] = 255
				is_new = true
	if is_new:
		changed.emit()


func explore_all() -> void:
	_explored.fill(255)
	changed.emit()


func is_explored(cell: Vector2) -> bool:
	var square: Vector2i = Vector2i((cell / SQUARE).floor())
	if not Rect2i(Vector2i.ZERO, size).has_point(square):
		return false
	return _explored[square.y * size.x + square.x] != 0


## How much of an area is explored, from 0 to 1.
func explored_share(area_cells: Rect2) -> float:
	var seen: int = 0
	var all: int = 0
	for y: int in size.y:
		for x: int in size.x:
			if area_cells.has_point((Vector2(x, y) + Vector2.ONE * 0.5) * SQUARE):
				all += 1
				seen += int(_explored[y * size.x + x] != 0)
	return float(seen) / maxi(all, 1)


func visit(location_id: StringName) -> void:
	if not visited.has(location_id):
		visited[location_id] = true
		changed.emit()


## White where explored. One pixel for each square.
func picture() -> Image:
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, _explored)


# --- Notes


## Returns false when the map is full.
func add_note(cell: Vector2, stamp: StringName, text: String) -> bool:
	var tuning: TuningTable = Content.tuning(&"worldmap")
	if notes.size() >= tuning.integer("notes.most"):
		return false
	var short: String = text.strip_edges().left(tuning.integer("notes.most_letters"))
	notes.append({"cell": cell, "stamp": stamp, "text": short})
	written.emit(notes.back())
	changed.emit()
	return true


func remove_note(index: int) -> void:
	notes.remove_at(index)
	changed.emit()


## The nearest note within a reach, or -1.
func note_near(cell: Vector2, reach_cells: float) -> int:
	var best: int = -1
	var best_distance: float = reach_cells
	for index: int in notes.size():
		var distance: float = cell.distance_to(notes[index]["cell"] as Vector2)
		if distance <= best_distance:
			best = index
			best_distance = distance
	return best


# --- Saving


func to_dict() -> Dictionary:
	var saved_notes: Array[Array] = []
	for note: Dictionary in notes:
		var cell: Vector2 = note["cell"]
		saved_notes.append([cell.x, cell.y, String(note["stamp"] as StringName), note["text"]])
	var places: Array[String] = []
	for id: StringName in visited:
		places.append(String(id))
	return {
		"size": [size.x, size.y],
		"explored": Marshalls.raw_to_base64(_packed()),
		"notes": saved_notes,
		"visited": places,
	}


func load_dict(data: Dictionary) -> void:
	var saved_size: Array = data["size"]
	# A region that has grown since is explored again, but the notes stay.
	if Vector2i(int(saved_size[0] as float), int(saved_size[1] as float)) == size:
		_unpack(Marshalls.base64_to_raw(data["explored"] as String))
	notes.clear()
	for saved: Array in data["notes"]:
		var cell: Vector2 = Vector2(saved[0] as float, saved[1] as float)
		notes.append(
			{"cell": cell, "stamp": StringName(saved[2] as String), "text": saved[3] as String}
		)
	visited.clear()
	for id: String in data["visited"]:
		visited[StringName(id)] = true
	changed.emit()


## One bit for each square.
func _packed() -> PackedByteArray:
	var bits: PackedByteArray = []
	bits.resize(ceili(_explored.size() / 8.0))
	for index: int in _explored.size():
		if _explored[index] != 0:
			bits[index >> 3] |= 1 << (index & 7)
	return bits


func _unpack(bits: PackedByteArray) -> void:
	for index: int in _explored.size():
		_explored[index] = 255 if bits[index >> 3] & (1 << (index & 7)) else 0
