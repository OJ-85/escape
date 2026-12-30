class_name RegionFill
extends RefCounted
## The ground between the locations of a region, cell by cell: roads, yards, paths, fences and
## clutter. Follows from the plan and the seed alone, so it is never saved.
##
## Everything that stands in the way keeps a free cell on every side, except fences, which keep
## gaps. So clutter can never cut a place off.

## What a cell means for movement. PLACE_ cells belong to a location, which builds them itself.
enum Cell { OPEN, SOLID, LOW, VEIL, PLACE_OPEN, PLACE_SHUT, OUTSIDE, WATER }

const NO_TILE: int = 255
const ROAD: int = 0
const VERGE: int = 1
const PATH: int = 2
const BORDER: int = 3
const FIRST_YARD: int = 4
const FENCE_INSET: int = 2
const PATH_WIDTH: int = 2
const TRIES: int = 6
## Where a scene has this ground, it shows what lies around it instead.
const SCENE_GROUND: String = "tile.world.grass"
## How far the ground around a place reaches into it, in cells: always, and at most on top.
const FRAY_LEAST: float = 1.0
const FRAY_MOST: float = 9.0
const PHYSICS: Dictionary[String, Cell] = {"solid": Cell.SOLID, "low": Cell.LOW, "veil": Cell.VEIL}

var plan: RegionPlan = null
var size: Vector2i = Vector2i.ZERO
## Asset IDs. `tiles` holds indices into this.
var palette: PackedStringArray = []
var tiles: PackedByteArray = []
var cells: PackedByteArray = []
## The ground to draw, also inside the places: indices into `paint_names`, or NO_TILE.
var paint: PackedByteArray = []
var paint_names: PackedStringArray = []
## What lies below the drawn roads, because their edges are finer than cells. Empty without them.
var under_roads: PackedByteArray = []
## Each is {cell, asset, angle}.
var props: Array[Dictionary] = []
## Scenes of what happened here, as {id, kind, cell}. Their things are in `props`.
var traces: Array[Dictionary] = []
## In the format of MapPart.markers.
var markers: Array[Dictionary] = []
## Stretches of road between two crossroads.
var road_pieces: Array[Rect2i] = []
## What joins the roofs, one level up.
var roofways: RegionRoofways = null

var _def: RegionDef = null
var _random: RandomNumberGenerator = null
var _fray_noise: FastNoiseLite = FastNoiseLite.new()
var _rough: Array = Content.tuning(&"worldgen").table("ground")["rough"]


func _init(from: RegionPlan, run_seed: int) -> void:
	plan = from
	_def = from.def
	size = _def.size_cells()
	_random = RegionGenerator.random_for(run_seed, "%s/ground" % _def.id)
	for key: String in ["road", "verge", "path", "border"]:
		palette.append(_def.ground[key] as String)
	for yard: Dictionary in _def.yards:
		palette.append(yard["tile"] as String)
	_fray_noise.seed = run_seed
	_fray_noise.frequency = 1.0 / 9.0
	tiles.resize(size.x * size.y)
	cells.resize(size.x * size.y)
	tiles.fill(FIRST_YARD)
	cells.fill(Cell.OUTSIDE)
	if plan.drawing == null:
		_lay_grid()
	else:
		RegionDrawnGround.new(self, _random).lay()
	_mix_paint()
	roofways = RegionRoofways.new(plan, run_seed)
	traces = RegionTraces.new(self, run_seed).lay()


## Joins the ground of the places to that around them, for RegionGroundLook.
func _mix_paint() -> void:
	paint = tiles.duplicate() if under_roads.is_empty() else under_roads.duplicate()
	var grown: PackedByteArray = under_roads
	paint_names = palette.duplicate()
	var region: String = String(_def.id).get_slice(".", 1)
	var scene_ground: String = String(MapTiles.of(region).asset_id(SCENE_GROUND))
	for place: RegionPlace in plan.places:
		var info: RegionPlaceInfo = place.info()
		var numbers: PackedInt32Array = []
		for tile_name: String in info.ground_names:
			var asset: String = String(MapTiles.of(region).asset_id(tile_name))
			if not paint_names.has(asset):
				paint_names.append(asset)
			numbers.append(paint_names.find(asset))
		for y: int in info.size.y:
			for x: int in info.size.x:
				var ground: int = info.ground[y * info.size.x + x]
				var index: int = (place.cell.y + y) * size.x + place.cell.x + x
				if ground == RegionPlaceInfo.NO_GROUND:
					paint[index] = NO_TILE
				elif (
					place.kind != RegionPlace.SCENE or paint_names[numbers[ground]] != scene_ground
				):
					paint[index] = numbers[ground]
		if place.kind != RegionPlace.SCENE and not under_roads.is_empty():
			_fray(place, grown)


## The open ground at the rim of a place gives way to what grows around it, so that nothing looks
## like a square cut out of the land. It is only a picture: what lies there and who can walk there
## stays the same.
func _fray(place: RegionPlace, grown: PackedByteArray) -> void:
	var area: Rect2i = place.area()
	var last: Vector2i = area.end - Vector2i.ONE
	# Soil on the water would look like a way across, and water on the land like none.
	var water: int = paint_names.find(_water_name())
	var rim: Dictionary[int, int] = {}
	for y: int in range(area.position.y, area.end.y):
		var is_end: bool = y == area.position.y or y == last.y
		for x: int in range(area.position.x, area.end.x, 1 if is_end else area.size.x - 1):
			var ground: int = paint[y * size.x + x]
			if ground != water:
				rim[ground] = rim.get(ground, 0) + 1
	var most: int = NO_TILE
	for ground: int in rim:
		if most == NO_TILE or rim[ground] > rim[most]:
			most = ground
	if most == NO_TILE or not paint_names[most] in _rough:
		return
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var inside: Vector2i = (Vector2i(x, y) - area.position).min(last - Vector2i(x, y))
			var index: int = y * size.x + x
			if paint[index] != most or grown[index] == water:
				continue
			if mini(inside.x, inside.y) < _fray_depth(x, y):
				paint[index] = grown[index]


func _water_name() -> String:
	var water: Dictionary = _def.drawn.get("water", {})
	return water.get("tile", "")


func _fray_depth(x: int, y: int) -> float:
	return FRAY_LEAST + FRAY_MOST * (_fray_noise.get_noise_2d(x, y) * 0.5 + 0.5)


func _lay_grid() -> void:
	_paint(_def.inner().grow(1), BORDER, Cell.SOLID)
	_paint(_def.inner(), FIRST_YARD, Cell.OPEN)
	_paint_roads()
	var yards: Dictionary[Vector2i, int] = _paint_blocks()
	_paint_closed(yards)
	for place: RegionPlace in plan.places:
		stamp(place)
	for place: RegionPlace in plan.places:
		_paint_paths(place)
	_dress(yards)


func cell_kind(cell: Vector2i) -> Cell:
	return cells[cell.y * size.x + cell.x] as Cell


func tile(cell: Vector2i) -> int:
	return tiles[cell.y * size.x + cell.x]


func is_walkable(cell: Vector2i) -> bool:
	return is_walkable_kind(cell_kind(cell))


static func is_walkable_kind(kind: int) -> bool:
	return kind == Cell.OPEN or kind == Cell.PLACE_OPEN or kind == Cell.VEIL


## Every cell that can be reached on foot from another, as one byte per cell.
func reachable_from(start: Vector2i) -> PackedByteArray:
	var seen: PackedByteArray = []
	seen.resize(cells.size())
	var queue: PackedInt32Array = [start.y * size.x + start.x]
	seen[queue[0]] = 1
	var steps: PackedInt32Array = [-1, 1, -size.x, size.x]
	var at: int = 0
	# The border keeps the search away from the rim of the array.
	while at < queue.size():
		var index: int = queue[at]
		at += 1
		for step: int in steps:
			var next: int = index + step
			if seen[next] == 0 and is_walkable_kind(cells[next]):
				seen[next] = 1
				queue.append(next)
	return seen


# --- Roads and yards


func _paint(area: Rect2i, tile_index: int, kind: Cell) -> void:
	for y: int in range(area.position.y, area.end.y):
		for index: int in range(y * size.x + area.position.x, y * size.x + area.end.x):
			tiles[index] = tile_index
			cells[index] = kind


func _paint_roads() -> void:
	var inner: Rect2i = _def.inner()
	var width: int = _def.road_cells
	var verge: int = int(_def.roads.get("verge_cells", 0.0) as float)
	for pass_inset: int in [0, verge]:
		var index: int = VERGE if pass_inset == 0 else ROAD
		for x: int in _def.blocks.x + 1:
			var corner: Vector2i = inner.position + Vector2i(x * _def.pitch(), 0)
			var strip: Rect2i = Rect2i(corner, Vector2i(width, inner.size.y))
			_paint(strip.grow(-pass_inset), index, Cell.OPEN)
		for y: int in _def.blocks.y + 1:
			var corner: Vector2i = inner.position + Vector2i(0, y * _def.pitch())
			var strip: Rect2i = Rect2i(corner, Vector2i(inner.size.x, width))
			_paint(strip.grow(-pass_inset), index, Cell.OPEN)
		if verge == 0:
			_paint_roads_without_verge()
			break
	for y: int in _def.blocks.y + 1:
		for x: int in _def.blocks.x + 1:
			var crossroad: Vector2i = inner.position + Vector2i(x, y) * _def.pitch()
			if x < _def.blocks.x:
				var along: Vector2i = Vector2i(_def.block_cells, width)
				road_pieces.append(Rect2i(crossroad + Vector2i(width, 0), along))
			if y < _def.blocks.y:
				var along: Vector2i = Vector2i(width, _def.block_cells)
				road_pieces.append(Rect2i(crossroad + Vector2i(0, width), along))


func _paint_roads_without_verge() -> void:
	for index: int in tiles.size():
		if tiles[index] == VERGE:
			tiles[index] = ROAD


## Gives every block its kind of yard. The blocks of one place share theirs, and the road
## between them disappears.
func _paint_blocks() -> Dictionary[Vector2i, int]:
	var yards: Dictionary[Vector2i, int] = {}
	for y: int in _def.blocks.y:
		for x: int in _def.blocks.x:
			var block: Vector2i = Vector2i(x, y)
			var yard: int = _pick_yard()
			if yards.has(block):
				continue
			var place: RegionPlace = plan.place_at_block(block)
			var group: Rect2i = place.blocks if place != null else Rect2i(block, Vector2i.ONE)
			for inner_y: int in range(group.position.y, group.end.y):
				for inner_x: int in range(group.position.x, group.end.x):
					yards[Vector2i(inner_x, inner_y)] = yard
			_paint(_def.block_area(group), FIRST_YARD + yard, Cell.OPEN)
	return yards


func _pick_yard() -> int:
	var total: float = 0.0
	for yard: Dictionary in _def.yards:
		total += yard["weight"] as float
	var luck: float = _random.randf() * total
	for index: int in _def.yards.size():
		luck -= _def.yards[index]["weight"] as float
		if luck < 0.0:
			return index
	return _def.yards.size() - 1


func _paint_closed(yards: Dictionary[Vector2i, int]) -> void:
	for piece: Vector3i in plan.closed:
		var block: Vector2i = Vector2i(piece.x, piece.y)
		var area: Rect2i = _def.block_area(Rect2i(block, Vector2i.ONE))
		if piece.z == 0:
			area = Rect2i(
				area.position.x - _def.road_cells, area.position.y, _def.road_cells, area.size.y
			)
		else:
			area = Rect2i(
				area.position.x, area.position.y - _def.road_cells, area.size.x, _def.road_cells
			)
		_paint(area, FIRST_YARD + yards[block], Cell.OPEN)


# --- Locations


func stamp(place: RegionPlace) -> void:
	var open: PackedByteArray = place.info().open
	for y: int in place.size.y:
		var row: int = (place.cell.y + y) * size.x + place.cell.x
		for x: int in place.size.x:
			tiles[row + x] = NO_TILE
			var is_open: bool = open[y * place.size.x + x] == 1
			cells[row + x] = Cell.PLACE_OPEN if is_open else Cell.PLACE_SHUT


## Straight from every exit to the road it faces.
func _paint_paths(place: RegionPlace) -> void:
	for exit: Vector2i in place.info().exits:
		var way: Vector2i = place.info().side_of(exit)
		var last: Vector2i = place.size - Vector2i.ONE
		var to_side: int = maxi((way * last).x, (way * last).y) - (exit * way).x - (exit * way).y
		var across: Vector2i = Vector2i(absi(way.y), absi(way.x))
		var at: Vector2i = place.cell + exit + way * (to_side + 1)
		while cell_kind(at) == Cell.OPEN and tile(at) >= FIRST_YARD:
			for offset: int in PATH_WIDTH:
				var cell: Vector2i = at + across * offset
				if cell_kind(cell) == Cell.OPEN and tile(cell) >= FIRST_YARD:
					tiles[cell.y * size.x + cell.x] = PATH
			at += way


# --- Things on the ground


func _dress(yards: Dictionary[Vector2i, int]) -> void:
	for piece: Rect2i in road_pieces:
		_add_line(piece)
		_add_lamps(piece)
		_scatter(_def.roads.get("clutter", []) as Array, piece, ROAD)
	for block: Vector2i in yards:
		var yard: Dictionary = _def.yards[yards[block]]
		var area: Rect2i = _def.block_area(Rect2i(block, Vector2i.ONE))
		if yard.has("fence") and plan.place_at_block(block) == null:
			_add_fence(yard["fence"] as Dictionary, area.grow(-FENCE_INSET))
		_scatter(yard.get("clutter", []) as Array, area, FIRST_YARD + yards[block])


func _add_prop(cell: Vector2i, asset: String, angle: float) -> void:
	props.append({"cell": cell, "asset": asset, "angle": angle})


func _add_line(piece: Rect2i) -> void:
	if not _def.roads.has("line"):
		return
	var line: Dictionary = _def.roads["line"]
	var is_level: bool = piece.size.x > piece.size.y
	var step: Vector2i = Vector2i.RIGHT if is_level else Vector2i.DOWN
	var middle: Vector2i = piece.position + Vector2i(step.y, step.x) * floori(_def.road_cells / 2.0)
	var every: int = int(line["every_cells"] as float)
	for along: int in range(floori(every / 2.0), _def.block_cells, every):
		var cell: Vector2i = middle + step * along
		if tile(cell) == ROAD:
			_add_prop(cell, line["asset"] as String, 0.0 if is_level else 90.0)


## On the pavement, on alternating sides, with the arm over the road.
func _add_lamps(piece: Rect2i) -> void:
	if not _def.roads.has("lamps"):
		return
	var lamps: Dictionary = _def.roads["lamps"]
	var is_level: bool = piece.size.x > piece.size.y
	var step: Vector2i = Vector2i.RIGHT if is_level else Vector2i.DOWN
	var across: Vector2i = Vector2i(step.y, step.x)
	var every: int = int(lamps["every_cells"] as float)
	var far_side: bool = _random.randf() < 0.5
	for along: int in range(floori(every / 4.0), _def.block_cells, every):
		var foot: Vector2i = piece.position + step * along
		var towards: Vector2i = across
		if far_side:
			foot += across * (_def.road_cells - 1)
			towards = -across
		far_side = not far_side
		var is_lit: bool = _random.randf() < (lamps["lit_share"] as float)
		if not _place(Rect2i(foot, Vector2i.ONE), VERGE, Cell.LOW):
			continue
		_add_prop(foot, lamps["asset"] as String, rad_to_deg(Vector2(towards).angle()))
		if is_lit:
			var props_of: Dictionary = {
				"colour": lamps["colour"], "radius_m": lamps["radius_m"], "flicker": 0.2
			}
			markers.append({"type": &"light", "cell": foot + towards, "props": props_of})


func _add_fence(fence: Dictionary, ring: Rect2i) -> void:
	var length: int = int(fence["length_cells"] as float)
	var share: float = fence["share"] as float
	var last: Vector2i = ring.end - Vector2i.ONE
	var sides: Array[Array] = [
		[ring.position, Vector2i.RIGHT, ring.size.x],
		[Vector2i(ring.position.x, last.y), Vector2i.RIGHT, ring.size.x],
		[ring.position, Vector2i.DOWN, ring.size.y],
		[Vector2i(last.x, ring.position.y), Vector2i.DOWN, ring.size.y],
	]
	for side: Array in sides:
		fence_line(
			fence["asset"] as String,
			side[0] as Vector2i,
			side[1] as Vector2i,
			side[2] as int,
			length,
			share
		)


## A straight fence of pieces, with at least one gap in it. It never runs across a drawn road.
func fence_line(
	asset: String, start: Vector2i, step: Vector2i, cells_long: int, length: int, share: float
) -> void:
	var count: int = floori(cells_long / float(length))
	if count < 1:
		return
	var gate: int = _random.randi_range(0, count - 1)
	for index: int in count:
		var stands: bool = _random.randf() < share and index != gate
		var from: Vector2i = start + step * index * length
		var area: Rect2i = Rect2i(from, step * (length - 1) + Vector2i.ONE)
		if stands and _all_open(area) and _is_off_road(area):
			_mark(area, Cell.LOW)
			_add_vaults(area, step)
			var angle: float = 0.0 if step == Vector2i.RIGHT else 90.0
			_add_prop(from + step * floori(length / 2.0), asset, angle)


func _is_off_road(area: Rect2i) -> bool:
	if plan.drawing == null:
		return true
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if plan.drawing.surface[y * size.x + x] != 0 or tile(Vector2i(x, y)) == PATH:
				return false
	return true


## Tells characters that find their way where they can vault a fence, in the format of mapc:
## one marker for each run within a chunk. Its way joins the walkable areas on both sides.
func _add_vaults(area: Rect2i, step: Vector2i) -> void:
	var length: int = maxi(area.size.x, area.size.y)
	var from: int = 0
	while from < length:
		var cell: Vector2i = area.position + step * from
		var along: int = cell.x if step == Vector2i.RIGHT else cell.y
		var run: int = mini(length - from, MapPart.CELLS - along % MapPart.CELLS)
		var low: float = RegionGround.CLEARANCE + 1
		var high: float = run * Units.PER_METRE - low
		var near: float = -RegionGround.CLEARANCE
		var far: float = Units.PER_METRE + RegionGround.CLEARANCE
		var way: PackedVector2Array = [
			Vector2(low, near), Vector2(high, near), Vector2(high, far), Vector2(low, far)
		]
		if step == Vector2i.DOWN:
			way = [Vector2(near, low), Vector2(far, low), Vector2(far, high), Vector2(near, high)]
		var axis: String = "y" if step == Vector2i.RIGHT else "x"
		markers.append({"type": &"vault", "cell": cell, "props": {"axis": axis}, "way": way})
		from += run


func _scatter(clutter: Array, area: Rect2i, surface: int) -> void:
	for entry: Dictionary in clutter:
		var expected: float = area.get_area() * (entry["per_hectare"] as float) / 10000.0
		var count: int = floori(expected + _random.randf())
		for _index: int in count:
			for _try: int in TRIES:
				if _scatter_one(entry, area, surface):
					break


func _scatter_one(entry: Dictionary, area: Rect2i, surface: int) -> bool:
	var angle: float = 0.0
	match entry.get("turn", "") as String:
		"any":
			angle = _random.randf_range(0.0, 360.0)
		"square":
			angle = 90.0 * _random.randi_range(0, 3)
		"along":
			angle = 180.0 * _random.randi_range(0, 1) + (90.0 if area.size.y > area.size.x else 0.0)
	var pair: Array = entry.get("size", [1.0, 1.0])
	var taken: Vector2i = Vector2i(int(pair[0] as float), int(pair[1] as float))
	if absf(sin(deg_to_rad(angle))) > 0.9 and taken.x != taken.y:
		taken = Vector2i(taken.y, taken.x)
	var room: Vector2i = area.size - taken
	if room.x < 0 or room.y < 0:
		return false
	var spot: Vector2i = Vector2i(_random.randi_range(0, room.x), _random.randi_range(0, room.y))
	var body: Rect2i = Rect2i(area.position + spot, taken)
	var middle: Vector2i = body.position + Vector2i(Vector2(body.size) / 2.0)
	if entry.has("physics"):
		if not _place(body, surface, PHYSICS[entry["physics"] as String]):
			return false
	elif tile(middle) != surface or cell_kind(middle) != Cell.OPEN:
		return false
	_add_prop(middle, entry["asset"] as String, angle)
	return true


## Claims cells for something that stands on them, if they and all their neighbours are free.
func _place(body: Rect2i, surface: int, kind: Cell) -> bool:
	for y: int in range(body.position.y, body.end.y):
		for x: int in range(body.position.x, body.end.x):
			if tile(Vector2i(x, y)) != surface:
				return false
	if not _all_open(body.grow(1)):
		return false
	_mark(body, kind)
	return true


func _all_open(area: Rect2i) -> bool:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if cells[y * size.x + x] != Cell.OPEN:
				return false
	return true


func _mark(area: Rect2i, kind: Cell) -> void:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			cells[y * size.x + x] = kind
