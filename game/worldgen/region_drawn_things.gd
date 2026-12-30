class_name RegionDrawnThings
extends RefCounted
## Everything that lies and stands about in a region with a drawn ground plan: lines, lamps and
## wrecks on the roads, fences, trees and litter beside them.
##
## Like in RegionFill, whatever stands in the way keeps a free cell on every side, so nothing can
## be cut off.

const TRIES: int = 6
const FENCE_PIECE: int = 4
const PLOT_GAP: int = 2

var ground: RegionDrawnGround = null
var fill: RegionFill = null
var drawing: RegionDrawing = null

var _def: RegionDef = null
var _random: RandomNumberGenerator = null
var _size: Vector2i = Vector2i.ZERO
var _strike: Dictionary = {}


func _init(on: RegionDrawnGround, random: RandomNumberGenerator) -> void:
	ground = on
	fill = on.fill
	drawing = on.drawing
	_def = fill.plan.def
	_random = random
	_size = fill.size
	_strike = on.strike


func dress() -> void:
	_dress_roads()
	_dress_land()


func _index(cell: Vector2i) -> int:
	return cell.y * _size.x + cell.x


## What a thing has turned into where something has happened, or nothing.
func _asset_in(cell: Vector2i, asset: String) -> String:
	if ground.struck[_index(cell)] == 0:
		return asset
	return (_strike.get("assets", {}) as Dictionary).get(asset, asset) as String


func _dress_roads() -> void:
	var kinds: Dictionary = _def.drawn["roads"]
	for index: int in drawing.roads.size():
		var road: Dictionary = drawing.roads[index]
		var look: Dictionary = kinds[String(road["kind"] as StringName)]
		if look.has("line"):
			_add_line(index, look["line"] as Dictionary)
		if look.has("lamps"):
			_add_lamps(index, look["lamps"] as Dictionary)
	_block_ends()
	# After all lamps and lines, so that the wrecks find their room last.
	var by_kind: Dictionary[StringName, PackedInt32Array] = {}
	var cells: PackedByteArray = fill.cells
	var surface: PackedByteArray = drawing.surface
	for index: int in cells.size():
		if surface[index] == 2 and cells[index] == RegionFill.Cell.OPEN:
			var kind: StringName = drawing.roads[drawing.road_of[index]]["kind"]
			if not by_kind.has(kind):
				by_kind[kind] = PackedInt32Array()
			by_kind[kind].append(index)
	for kind: StringName in by_kind:
		_scatter(kinds[String(kind)].get("clutter", []) as Array, by_kind[kind])
		if _strike.has("road_clutter"):
			_scatter(_strike["road_clutter"] as Array, _only_struck(by_kind[kind]))


## Paint or rails in the middle of a road. They stop where another road crosses.
func _add_line(road: int, line: Dictionary) -> void:
	var every: float = line["every_cells"]
	var points: PackedVector2Array = drawing.roads[road]["at"]
	var half: float = (drawing.roads[road]["width"] as float) / 2.0
	for step: Dictionary in RegionDrawing.steps_along(points, every, every / 2.0):
		var at: Vector2 = step["at"]
		var along: Vector2 = Vector2.from_angle(step["heading"] as float)
		var is_clear: bool = true
		for off: Vector2 in [
			Vector2.ZERO, along * 1.5, -along * 1.5, along.orthogonal() * (half - 1.5)
		]:
			var cell: Vector2i = Vector2i((at + off).floor())
			if (
				not _is_inside(cell)
				or fill.cell_kind(cell) in [RegionFill.Cell.PLACE_OPEN, RegionFill.Cell.PLACE_SHUT]
			):
				is_clear = false
			elif drawing.road_of[_index(cell)] != road:
				is_clear = false
		if is_clear or line.get("crosses", false) and _is_free_of_places(Vector2i(at.floor())):
			_add_at(at, line["asset"] as String, rad_to_deg(step["heading"] as float))


func _is_free_of_places(cell: Vector2i) -> bool:
	return (
		_is_inside(cell)
		and not fill.cell_kind(cell) in [RegionFill.Cell.PLACE_OPEN, RegionFill.Cell.PLACE_SHUT]
	)


## On the pavement, on alternating sides, with the arm over the road.
func _add_lamps(road: int, lamps: Dictionary) -> void:
	var every: float = lamps["every_cells"]
	var points: PackedVector2Array = drawing.roads[road]["at"]
	var side: float = 1.0 if _random.randf() < 0.5 else -1.0
	var out: float = (drawing.roads[road]["width"] as float) / 2.0 - 0.5
	for step: Dictionary in RegionDrawing.steps_along(points, every, every / 4.0):
		side = -side
		var is_lit: bool = _random.randf() < (lamps["lit_share"] as float)
		var across: Vector2 = Vector2.from_angle((step["heading"] as float) + side * PI / 2.0)
		var foot: Vector2i = Vector2i(((step["at"] as Vector2) + across * out).floor())
		if not _is_inside(foot) or drawing.surface[_index(foot)] == 2:
			continue
		if not _claim([foot], RegionFill.Cell.LOW):
			continue
		_add_at(
			Vector2(foot) + Vector2.ONE * 0.5,
			lamps["asset"] as String,
			rad_to_deg((-across).angle())
		)
		if is_lit and ground.struck[_index(foot)] == 0:
			var props_of: Dictionary = {
				"colour": lamps["colour"], "radius_m": lamps["radius_m"], "flicker": 0.2
			}
			var under: Vector2i = Vector2i((Vector2(foot) + Vector2.ONE * 0.5 - across).floor())
			fill.markers.append({"type": &"light", "cell": under, "props": props_of})


## Where a road leaves the region, something stands across it.
func _block_ends() -> void:
	var blocks: Array = _def.drawn.get("road_ends", [])
	if blocks.is_empty():
		return
	var land: Rect2 = Rect2(_def.inner())
	for road: Dictionary in drawing.roads:
		for step: Dictionary in RegionDrawing.steps_along(
			road["at"] as PackedVector2Array, 1.0, 0.0
		):
			var at: Vector2 = step["at"]
			var from_edge: Vector2 = (at - land.position).min(land.end - at)
			var depth: float = minf(from_edge.x, from_edge.y)
			if depth < 0.5 or depth > 1.5 or not _is_free_of_places(Vector2i(at.floor())):
				continue
			var asset: String = blocks[_random.randi_range(0, blocks.size() - 1)]
			var turn: float = (step["heading"] as float) + PI / 2.0
			var half: float = (road["width"] as float) / 2.0
			var off: float = -half + 1.5
			while off < half:
				var sway: float = _random.randf_range(-12.0, 12.0)
				_add_at(at + Vector2.from_angle(turn) * off, asset, rad_to_deg(turn) + sway)
				off += 3.0


func _dress_land() -> void:
	var plots: Dictionary = _def.drawn.get("plots", {})
	for place: RegionPlace in fill.plan.places:
		if (
			not plots.is_empty()
			and Array(place.info().tags).any(
				func(tag: String) -> bool: return tag in (plots["tags"] as Array)
			)
		):
			_fence_plot(place, plots)
	for fence: Dictionary in drawing.fences:
		var from: Vector2i = fence["from"]
		var span: Vector2i = (fence["to"] as Vector2i) - from
		var step: Vector2i = Vector2i.RIGHT if span.x > span.y else Vector2i.DOWN
		fill.fence_line(
			fence["asset"] as String,
			from,
			step,
			maxi(span.x, span.y),
			FENCE_PIECE,
			fence["share"] as float
		)
	var open: Array[PackedInt32Array] = []
	var wild: Array[PackedInt32Array] = []
	for _yard_kind: Dictionary in _def.yards:
		open.append(PackedInt32Array())
		wild.append(PackedInt32Array())
	var cells: PackedByteArray = fill.cells
	var tiles: PackedByteArray = fill.tiles
	var surface: PackedByteArray = drawing.surface
	var yards: PackedByteArray = ground.yards
	for index: int in cells.size():
		if surface[index] != 0 or tiles[index] == RegionFill.PATH:
			continue
		var kind: int = cells[index]
		if kind == RegionFill.Cell.OPEN:
			open[yards[index]].append(index)
		elif kind == RegionFill.Cell.LOW or kind == RegionFill.Cell.OUTSIDE:
			wild[yards[index]].append(index)
	for yard: int in _def.yards.size():
		var clutter: Array = _def.yards[yard].get("clutter", [])
		_scatter(clutter, open[yard])
		if _strike.has("clutter"):
			_scatter(_strike["clutter"] as Array, _only_struck(open[yard]))
	_grow_edge(_def.drawn.get("edge_growth", []) as Array, wild)


## Inside the edge nobody walks, so its trees need no room of their own.
func _grow_edge(growth: Array, wild: Array[PackedInt32Array]) -> void:
	var all: PackedInt32Array = []
	for cells: PackedInt32Array in wild:
		all.append_array(cells)
	for entry: Dictionary in growth:
		for _one: int in _count(entry, all.size()):
			var index: int = all[_random.randi_range(0, all.size() - 1)]
			var cell: Vector2i = Vector2i(index % _size.x, floori(index / float(_size.x)))
			# Close to the end of a cell the sum can round up to the next one, even outside the map.
			var at: Vector2 = Vector2(cell) + Vector2(_random.randf(), _random.randf())
			_add_at(at, _asset_in(cell, entry["asset"] as String), _random.randf() * 360.0)


func _fence_plot(place: RegionPlace, plots: Dictionary) -> void:
	var ring: Rect2i = place.area().grow(PLOT_GAP)
	var last: Vector2i = ring.end - Vector2i.ONE
	var front: Vector2i = place.info().side_of(place.info().exits[0])
	var sides: Dictionary[Vector2i, Array] = {
		Vector2i.UP: [ring.position, Vector2i.RIGHT, ring.size.x],
		Vector2i.DOWN: [Vector2i(ring.position.x, last.y), Vector2i.RIGHT, ring.size.x],
		Vector2i.LEFT: [ring.position, Vector2i.DOWN, ring.size.y],
		Vector2i.RIGHT: [Vector2i(last.x, ring.position.y), Vector2i.DOWN, ring.size.y],
	}
	for side: Vector2i in sides:
		if side != front:
			var line: Array = sides[side]
			fill.fence_line(
				plots["asset"] as String,
				line[0] as Vector2i,
				line[1] as Vector2i,
				line[2] as int,
				FENCE_PIECE,
				plots["share"] as float
			)


func _only_struck(cells: PackedInt32Array) -> PackedInt32Array:
	var result: PackedInt32Array = []
	for index: int in cells:
		if ground.struck[index] == 1:
			result.append(index)
	return result


func _count(entry: Dictionary, cells: int) -> int:
	return floori(cells * (entry["per_hectare"] as float) / 10000.0 + _random.randf())


func _scatter(clutter: Array, cells: PackedInt32Array) -> void:
	if cells.is_empty():
		return
	for entry: Dictionary in clutter:
		for _one: int in _count(entry, cells.size()):
			for _try: int in TRIES:
				var index: int = cells[_random.randi_range(0, cells.size() - 1)]
				if _scatter_one(entry, Vector2i(index % _size.x, floori(index / float(_size.x)))):
					break


func _scatter_one(entry: Dictionary, cell: Vector2i) -> bool:
	var angle: float = 0.0
	match entry.get("turn", "") as String:
		"any":
			angle = _random.randf() * TAU
		"square":
			angle = PI / 2.0 * _random.randi_range(0, 3)
		"along":
			angle = drawing.heading(cell) + PI * _random.randi_range(0, 1)
			angle += _random.randf_range(-0.12, 0.12)
	var pair: Array = entry.get("size", [1.0, 1.0])
	var at: Vector2 = Vector2(cell) + Vector2(_random.randf(), _random.randf())
	if entry.has("physics"):
		var body: Array[Vector2i] = _footprint(
			at, Vector2(pair[0] as float, pair[1] as float), angle
		)
		if not _claim(body, RegionFill.PHYSICS[entry["physics"] as String]):
			return false
	elif fill.cell_kind(cell) != RegionFill.Cell.OPEN:
		return false
	_add_at(at, _asset_in(cell, entry["asset"] as String), rad_to_deg(angle))
	return true


## The cells below a thing of some length and width that is turned by any angle.
static func _footprint(at: Vector2, span: Vector2, angle: float) -> Array[Vector2i]:
	if span == Vector2.ONE:
		return [Vector2i(at.floor())]
	var result: Array[Vector2i] = []
	var reach: int = ceili(span.length() / 2.0)
	var middle: Vector2i = Vector2i(at.floor())
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var cell: Vector2i = middle + Vector2i(x, y)
			var off: Vector2 = (Vector2(cell) + Vector2.ONE * 0.5 - at).rotated(-angle).abs()
			if off.x < span.x / 2.0 and off.y < span.y / 2.0:
				result.append(cell)
	return result


## Takes cells for something that stands on them, if they and all their neighbours are free.
func _claim(body: Array[Vector2i], kind: RegionFill.Cell) -> bool:
	for cell: Vector2i in body:
		for y: int in range(cell.y - 1, cell.y + 2):
			for x: int in range(cell.x - 1, cell.x + 2):
				if not _is_inside(Vector2i(x, y)):
					return false
				if fill.cells[y * _size.x + x] != RegionFill.Cell.OPEN:
					return false
	for cell: Vector2i in body:
		if fill.tiles[_index(cell)] == RegionFill.PATH:
			return false
	for cell: Vector2i in body:
		fill.cells[_index(cell)] = kind
	return not body.is_empty()


func _is_inside(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, _size).has_point(cell)


func _add_at(at: Vector2, asset: String, angle: float) -> void:
	var cell: Vector2i = Vector2i(at.floor())
	if _is_inside(cell):
		var offset: Vector2 = at - Vector2(cell) - Vector2.ONE * 0.5
		fill.props.append({"cell": cell, "asset": asset, "angle": angle, "offset": offset})
