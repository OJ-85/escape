class_name MapPart
extends Resource
## One chunk of one height level of a location, as compiled by tools/mapc. Pure data, so a
## location costs almost nothing until its chunks are built. MapChunk turns it into nodes.
##
## Cells and points count from the corner of the chunk. Rectangles are x, y, width, height.

const CELLS: int = 16
## Tile rows hold one character per cell: this one plus an index into the palette, or a dot.
const FIRST_TILE: int = 48
const NO_TILE: int = 46

@export var level: Layers.Level = Layers.Level.STREET
@export var chunk: Vector2i = Vector2i.ZERO
## Tile names, such as "wall", or whole asset IDs.
@export var palette: PackedStringArray = []
@export var ground: PackedStringArray = []
@export var top: PackedStringArray = []
## Collision per physics category, in cells.
@export var solid: PackedInt32Array = []
@export var low: PackedInt32Array = []
@export var veil: PackedInt32Array = []
@export var gap: PackedInt32Array = []
@export var walk_points: PackedVector2Array = []
@export var walk_polygons: Array[PackedInt32Array] = []
@export var prop_cells: Array[Vector2i] = []
@export var prop_assets: PackedStringArray = []
## In degrees. Empty when no prop is turned.
@export var prop_angles: PackedFloat32Array = []
## How far each prop stands from the middle of its cell, in cells. Empty when none does.
@export var prop_offsets: PackedVector2Array = []
## See MapMarker. Their cells count from the corner of the location.
@export var markers: Array[Dictionary] = []


static func rects(numbers: PackedInt32Array, scale: float) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for at: int in range(0, numbers.size(), 4):
		var from: Vector2 = Vector2(numbers[at], numbers[at + 1])
		result.append(Rect2(from * scale, Vector2(numbers[at + 2], numbers[at + 3]) * scale))
	return result
