class_name RegionDrawnGround
extends RefCounted
## Fills the cells of a region that has a drawn ground plan: roads that bend, a river, woods, a
## wild edge instead of a wall, and paths from the doors to the road. RegionDrawnThings then puts
## things on it. Only water and the edge can cut a place off, and those follow the drawing.

## How deep the wild edge reaches into the region, in cells: always, and at most on top.
const EDGE_LEAST: float = 2.0
const EDGE_MOST: float = 15.0
## The size of its bays, and how far it stays away from places.
const EDGE_WAVE: float = 26.0
const EDGE_GAP: int = 3
## Yards change about this often, in cells.
const YARD_PITCH: int = 38
const PATH_REACH: int = 1600
const PIECE_EVERY: float = 24.0
const AROUND: Array[Vector2i] = [
	Vector2i(0, 0),
	Vector2i(1, 0),
	Vector2i(2, 0),
	Vector2i(0, 1),
	Vector2i(1, 1),
	Vector2i(2, 1),
	Vector2i(0, 2),
	Vector2i(1, 2),
	Vector2i(2, 2)
]
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var fill: RegionFill = null
var drawing: RegionDrawing = null
## For each cell the kind of yard it would have without roads and places.
var yards: PackedByteArray = []
## Cells in the part of the region where something has happened.
var struck: PackedByteArray = []
var strike: Dictionary = {}

var _def: RegionDef = null
var _random: RandomNumberGenerator = null
var _size: Vector2i = Vector2i.ZERO
var _noise: FastNoiseLite = FastNoiseLite.new()
## Index in the palette for each kind of road, and for its pavement.
var _road_tiles: Dictionary[StringName, Vector2i] = {}
## Which tiles have turned into which.
var _swaps: Dictionary[int, int] = {}


func _init(target: RegionFill, random: RandomNumberGenerator) -> void:
	fill = target
	drawing = target.plan.drawing
	_def = target.plan.def
	_random = random
	_size = target.size
	_noise.seed = random.randi()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_noise.frequency = 1.0 / EDGE_WAVE


func lay() -> void:
	_find_struck()
	_lay_yards()
	_lay_surface()
	for place: RegionPlace in fill.plan.places:
		fill.stamp(place)
	_lay_edge()
	_note_road_pieces()
	for place: RegionPlace in fill.plan.places:
		_lay_paths(place)
	_strike_ground()
	fill.under_roads = fill.tiles.duplicate()
	for index: int in fill.tiles.size():
		if drawing.surface[index] == 1 or drawing.surface[index] == 2:
			fill.under_roads[index] = _struck_tile(index, RegionFill.FIRST_YARD + yards[index])
	for place: RegionPlace in fill.plan.places:
		_lay_under(place)
	RegionDrawnThings.new(self, _random).dress()


## What would grow where a place stands. Scenes lie in it, see RegionFill.SCENE_GROUND, and it
## reaches into the rim of all others.
func _lay_under(place: RegionPlace) -> void:
	for y: int in range(place.area().position.y, place.area().end.y):
		for x: int in range(place.area().position.x, place.area().end.x):
			var index: int = y * _size.x + x
			fill.under_roads[index] = _struck_tile(index, RegionFill.FIRST_YARD + yards[index])


func _index(cell: Vector2i) -> int:
	return cell.y * _size.x + cell.x


func _tile_index(asset: String) -> int:
	if not fill.palette.has(asset):
		fill.palette.append(asset)
	return fill.palette.find(asset)


# --- Ground


## Yards have no straight borders: each cell belongs to the nearest of many scattered points.
func _lay_yards() -> void:
	var across: Vector2i = Vector2i((Vector2(_size) / YARD_PITCH).ceil()) + Vector2i.ONE * 2
	var points: PackedVector2Array = []
	var kinds: PackedByteArray = []
	var weights: PackedFloat32Array = []
	for yard: Dictionary in _def.yards:
		weights.append(yard["weight"] as float)
	for y: int in across.y:
		for x: int in across.x:
			var off: Vector2 = Vector2(_random.randf(), _random.randf()) - Vector2.ONE * 0.5
			points.append((Vector2(x, y) - Vector2.ONE * 0.5 + off) * YARD_PITCH)
			kinds.append(_random.rand_weighted(weights))
	yards.resize(_size.x * _size.y)
	# Two cells at a time are fine enough, and four times as fast.
	for y: int in range(0, _size.y, 2):
		for x: int in range(0, _size.x, 2):
			var at: Vector2 = Vector2(x, y) + _sway(x, y) * 6.0
			var home: Vector2i = Vector2i((at / YARD_PITCH).round())
			var nearest: float = INF
			var kind: int = 0
			for step: Vector2i in AROUND:
				var near: Vector2i = home + step
				if near.x >= across.x or near.y >= across.y:
					continue
				var point: int = near.y * across.x + near.x
				var distance: float = at.distance_squared_to(points[point])
				if distance < nearest:
					nearest = distance
					kind = kinds[point]
			_set_yard(x, y, kind)
	for ground: Dictionary in drawing.grounds:
		_lay_drawn_yard(ground)
	for index: int in yards.size():
		fill.tiles[index] = RegionFill.FIRST_YARD + yards[index]


func _lay_drawn_yard(ground: Dictionary) -> void:
	var kind: int = _yard(ground["yard"] as String)
	var shape: PackedVector2Array = ground["shape"]
	var low: Vector2 = shape[0]
	var high: Vector2 = shape[0]
	for corner: Vector2 in shape:
		low = low.min(corner)
		high = high.max(corner)
	var from: Vector2i = Vector2i(low.floor()).maxi(0)
	var to: Vector2i = Vector2i(high.ceil()).min(_size)
	for y: int in range(from.y - from.y % 2, to.y, 2):
		for x: int in range(from.x - from.x % 2, to.x, 2):
			if Geometry2D.is_point_in_polygon(Vector2(x, y) + _sway(x, y) * 5.0, shape):
				_set_yard(x, y, kind)


## How far the border of a yard wanders at a cell, at most 1 each way.
func _sway(x: int, y: int) -> Vector2:
	return Vector2(
		_noise.get_noise_2d(x * 2.0, y * 2.0), _noise.get_noise_2d(y * 2.0, x * 2.0 + 500.0)
	)


func _set_yard(x: int, y: int, kind: int) -> void:
	var index: int = y * _size.x + x
	yards[index] = kind
	if x + 1 < _size.x:
		yards[index + 1] = kind
	if y + 1 < _size.y:
		yards[index + _size.x] = kind
		if x + 1 < _size.x:
			yards[index + _size.x + 1] = kind


func _yard(yard_name: String) -> int:
	for index: int in _def.yards.size():
		if _def.yards[index].get("name", "") == yard_name:
			return index
	push_error("%s has no yard called %s" % [_def.id, yard_name])
	return 0


func _lay_surface() -> void:
	var kinds: Dictionary = _def.drawn["roads"]
	for kind: String in kinds:
		var look: Dictionary = kinds[kind]
		_road_tiles[StringName(kind)] = Vector2i(
			_tile_index(look["tile"] as String),
			_tile_index(look.get("verge_tile", look["tile"]) as String)
		)
	var of_road: PackedInt32Array = []
	var of_verge: PackedInt32Array = []
	for road: Dictionary in drawing.roads:
		of_road.append(_road_tiles[road["kind"]].x)
		of_verge.append(_road_tiles[road["kind"]].y)
	var water: int = 0
	var bank: int = 0
	if _def.drawn.has("water"):
		water = _tile_index(_def.drawn["water"]["tile"] as String)
		bank = _tile_index(_def.drawn["water"]["bank"] as String)
	var land: Rect2i = _def.inner()
	for y: int in range(land.position.y, land.end.y):
		for index: int in range(y * _size.x + land.position.x, y * _size.x + land.end.x):
			fill.cells[index] = RegionFill.Cell.OPEN
	for index: int in drawing.surface.size():
		match drawing.surface[index]:
			0:
				pass
			1:
				fill.tiles[index] = of_verge[drawing.road_of[index]]
			2:
				fill.tiles[index] = of_road[drawing.road_of[index]]
			3:
				fill.tiles[index] = water
				if fill.cells[index] == RegionFill.Cell.OPEN:
					fill.cells[index] = RegionFill.Cell.WATER
				for step: int in [-2, 2, -2 * _size.x, 2 * _size.x]:
					var next: int = index + step
					if next >= 0 and next < fill.tiles.size() and drawing.surface[next] == 0:
						fill.tiles[next] = bank


## Stretches of street outside the places, as in a grid.
func _note_road_pieces() -> void:
	for road: Dictionary in drawing.roads:
		if (road["verge"] as float) <= 0.0:
			continue
		var half: int = floori((road["width"] as float) / 2.0) - 1
		for step: Dictionary in RegionDrawing.steps_along(
			road["at"] as PackedVector2Array, PIECE_EVERY, PIECE_EVERY / 2.0
		):
			var middle: Vector2i = Vector2i((step["at"] as Vector2).floor())
			if (
				_def.inner().grow(-half).has_point(middle)
				and fill.cell_kind(middle) == RegionFill.Cell.OPEN
			):
				fill.road_pieces.append(Rect2i(middle, Vector2i.ONE).grow(half))


## The region ends in a thicket with bays and tongues. It leaves room around the places, and a
## road runs on into it until something blocks it.
func _lay_edge() -> void:
	var land: Rect2i = _def.inner()
	var kept: Array[Rect2i] = []
	for place: RegionPlace in fill.plan.places:
		kept.append(place.area().grow(EDGE_GAP))
	var wild: int = RegionFill.FIRST_YARD + _yard(_def.drawn["edge"] as String)
	for y: int in _size.y:
		for x: int in _size.x:
			var cell: Vector2i = Vector2i(x, y)
			var index: int = y * _size.x + x
			var kind: int = fill.cells[index]
			if kind != RegionFill.Cell.OPEN and kind != RegionFill.Cell.OUTSIDE:
				continue
			var on_road: bool = drawing.surface[index] == 1 or drawing.surface[index] == 2
			if kind == RegionFill.Cell.OUTSIDE:
				if not on_road and drawing.surface[index] != 3:
					fill.tiles[index] = wild
				continue
			var from_edge: Vector2i = (cell - land.position).min(land.end - Vector2i.ONE - cell)
			var depth: float = mini(from_edge.x, from_edge.y)
			var limit: float = EDGE_LEAST
			if not on_road:
				limit += EDGE_MOST * maxf(_noise.get_noise_2d(x, y) * 0.5 + 0.5, 0.0)
			if depth >= limit:
				continue
			if depth >= EDGE_LEAST and _is_kept(cell, kept):
				continue
			fill.cells[index] = RegionFill.Cell.LOW
			if not on_road:
				fill.tiles[index] = wild
				yards[index] = wild - RegionFill.FIRST_YARD


func _is_kept(cell: Vector2i, kept: Array[Rect2i]) -> bool:
	for area: Rect2i in kept:
		if area.has_point(cell):
			return true
	return false


## From every exit to the nearest road, by the shortest way over open ground.
func _lay_paths(place: RegionPlace) -> void:
	if place.kind == RegionPlace.SCENE:
		return
	for exit: Vector2i in place.info().exits:
		var start: Vector2i = place.cell + exit
		var from: Dictionary[Vector2i, Vector2i] = {start: start}
		var queue: Array[Vector2i] = [start]
		var at: int = 0
		while at < queue.size() and at < PATH_REACH:
			var here: Vector2i = queue[at]
			at += 1
			var surface: int = drawing.surface[_index(here)]
			if (surface == 1 or surface == 2) and fill.cell_kind(here) == RegionFill.Cell.OPEN:
				_tread(here, from)
				break
			for step: Vector2i in SIDES:
				var next: Vector2i = here + step
				var kind: int = fill.cell_kind(next)
				var is_own: bool = (
					place.area().has_point(next) and kind == RegionFill.Cell.PLACE_OPEN
				)
				if not from.has(next) and (kind == RegionFill.Cell.OPEN or is_own):
					from[next] = here
					queue.append(next)


func _tread(last: Vector2i, from: Dictionary[Vector2i, Vector2i]) -> void:
	var at: Vector2i = last
	while from[at] != at:
		at = from[at]
		for offset: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN]:
			var cell: Vector2i = at + offset
			var index: int = _index(cell)
			if fill.cells[index] == RegionFill.Cell.OPEN and drawing.surface[index] == 0:
				fill.tiles[index] = RegionFill.PATH


# --- What has happened to one part of the region


func _find_struck() -> void:
	strike = fill.plan.condition_rules()
	struck.resize(_size.x * _size.y)
	if strike.is_empty():
		return
	var middle: Vector2 = fill.plan.condition["cell"] as Vector2i
	var radius: float = fill.plan.condition["radius"]
	for y: int in _size.y:
		for x: int in _size.x:
			var reach: float = radius * (1.0 + 0.35 * _noise.get_noise_2d(x * 0.7, y * 0.7))
			if Vector2(x, y).distance_to(middle) < reach:
				struck[y * _size.x + x] = 1


func _strike_ground() -> void:
	var tiles: Dictionary = strike.get("tiles", {})
	for asset: String in tiles:
		if fill.palette.has(asset):
			_swaps[fill.palette.find(asset)] = _tile_index(tiles[asset] as String)
	if not _swaps.is_empty():
		for index: int in fill.tiles.size():
			fill.tiles[index] = _struck_tile(index, fill.tiles[index])


func _struck_tile(index: int, tile: int) -> int:
	if struck[index] == 0 or not _swaps.has(tile):
		return tile
	var at: Vector2 = Vector2(index % _size.x, floori(index / float(_size.x))) * 3.0
	var luck: float = _noise.get_noise_2d(at.x + 900.0, at.y) * 0.5 + 0.5
	return _swaps[tile] if luck < (strike.get("tiles_share", 1.0) as float) else tile
