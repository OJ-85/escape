class_name MapLocation
extends Node2D
## A compiled location. Put it anywhere in the world, unrotated and unscaled: WorldStreamer
## builds the chunks near the player and removes them again.

const GROUP: StringName = &"world_locations"

@export var location_id: StringName = &""
@export var name_key: StringName = &""
@export var tags: PackedStringArray = []
@export var size_cells: Vector2i = Vector2i.ZERO
@export var parts: Array[MapPart] = []

## Draws the whole ground of the location when set, instead of the tiles in `ground`.
var ground_look: Material = null

var _by_chunk: Dictionary[Vector2i, Array] = {}


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	for part: MapPart in parts:
		if not _by_chunk.has(part.chunk):
			_by_chunk[part.chunk] = []
		_by_chunk[part.chunk].append(part)


## The part of the region name in the ID, such as "millrace".
func region() -> String:
	return String(location_id).get_slice(".", 1)


## The area it covers in the world.
func bounds() -> Rect2:
	return Rect2(global_position, Vector2(size_cells) * Units.PER_METRE)


func chunks() -> Array[Vector2i]:
	return _by_chunk.keys()


func chunk_bounds(chunk: Vector2i) -> Rect2:
	var size: Vector2 = Vector2.ONE * Units.m(MapPart.CELLS)
	return Rect2(global_position + Vector2(chunk) * size, size).intersection(bounds())


func parts_in(chunk: Vector2i) -> Array[MapPart]:
	var result: Array[MapPart] = []
	result.assign(_by_chunk.get(chunk, []))
	return result


## The centre of a cell.
func cell_to_world(cell: Vector2i) -> Vector2:
	return global_position + (Vector2(cell) + Vector2.ONE * 0.5) * Units.PER_METRE


func world_to_cell(at: Vector2) -> Vector2i:
	return Vector2i(((at - global_position) / Units.PER_METRE).floor())


## Every marker of a type in the whole location, loaded or not. For planning, such as finding
## the exits. Things that appear in play should follow WorldMapEvents.chunk_loaded instead.
func markers(type: StringName) -> Array[MapMarker]:
	var result: Array[MapMarker] = []
	for part: MapPart in parts:
		for data: Dictionary in part.markers:
			if data["type"] == type:
				result.append(MapMarker.from_data(data, part, self))
	return result
