class_name RegionDrawing
extends RefCounted
## The ground plan of a region as somebody drew it: roads that bend, water, woods and fences,
## and where certain places may stand. The files are in content/regions/_plans. All numbers in
## them are metres from the north-west corner of the part that can be walked on.
##
## One run uses one drawing of its region, perhaps mirrored, and only some of its optional roads.
## That choice is `key`, and it is all a saved run needs.

const FOLDER: String = "res://content/regions/_plans"
const SMOOTHINGS: int = 2
const NO_ROAD: int = 255
const FAR: float = 4.0
## Headings of roads are kept in steps of this many degrees, so that they fit in a byte.
const HEADING_STEP: float = 1.5
## Most drawings are used many times in a row, by tests and by travellers.
const KEPT: int = 6

static var _known: Dictionary[String, RegionDrawing] = {}

var key: String = ""
## Each is {kind, at, width, verge}. `at` is a smooth line in cells of the region.
var roads: Array[Dictionary] = []
## Each is {at, width}.
var waters: Array[Dictionary] = []
## Each is {yard, shape}.
var grounds: Array[Dictionary] = []
## Each is {asset, from, to, share}. They run straight, from west to east or north to south.
var fences: Array[Dictionary] = []
## By location ID: {anchor, at}. The cell `anchor` of the place stands on one of the points.
var spots: Dictionary[StringName, Dictionary] = {}
## Middles of the building lots of a dense town. Where there are none, places without a spot stand
## anywhere along the roads.
var lots: PackedVector2Array = []

var size: Vector2i = Vector2i.ZERO
## For each cell: the index of its road, or NO_ROAD.
var road_of: PackedByteArray = []
## For each cell of a road: which way it runs, in steps of HEADING_STEP.
var heading_of: PackedByteArray = []
## For each cell: how far its middle is from the edge of the nearest road, without the pavement.
## Negative on the road, and FAR where none is near. Pictures need it, because a slanting kerb
## made of whole cells looks like stairs.
var edge_of: PackedFloat32Array = []
## For each cell: the road that `edge_of` belongs to.
var beside: PackedByteArray = []
## For each cell: 0 for land, 1 for the pavement, 2 for the road and 3 for water.
var surface: PackedByteArray = []

## Sums of the cells that are taken, for quick questions about rectangles.
var _sums: PackedInt32Array = []
var _fronts: Array[Dictionary] = []


## The names of the drawings a region can use.
static func names(def: RegionDef) -> Array[String]:
	var result: Array[String] = []
	result.assign(def.drawn.get("plans", []) as Array)
	return result


## Picks a drawing, its mirroring and its roads for a run.
static func pick(def: RegionDef, random: RandomNumberGenerator) -> RegionDrawing:
	var all: Array[String] = names(def)
	var plan_name: String = all[random.randi_range(0, all.size() - 1)]
	var data: Dictionary = _read(def, plan_name)
	var flip: String = ""
	for axis: String in data.get("flips", []):
		if random.randf() < 0.5:
			flip += axis
	var open: String = ""
	for road: Dictionary in data["roads"]:
		open += "1" if random.randf() < (road.get("chance", 1.0) as float) else "0"
	return of(def, "%s/%s/%s" % [plan_name, flip, open])


## The drawing that a key stands for, or null when it no longer exists.
static func of(def: RegionDef, wanted: String) -> RegionDrawing:
	var id: String = "%s:%s" % [def.id, wanted]
	if _known.has(id):
		return _known[id]
	var words: PackedStringArray = wanted.split("/")
	if words.size() != 3 or not names(def).has(words[0]):
		return null
	var data: Dictionary = _read(def, words[0])
	if words[2].length() != (data["roads"] as Array).size():
		return null
	if _known.size() >= KEPT:
		_known.erase(_known.keys()[0])
	_known[id] = RegionDrawing.new(def, data, wanted, words[1], words[2])
	return _known[id]


static func _read(def: RegionDef, plan_name: String) -> Dictionary:
	var path: String = "%s/%s/%s.json" % [FOLDER, String(def.id).get_slice(".", 1), plan_name]
	return JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary


func _init(def: RegionDef, data: Dictionary, own_key: String, flip: String, open: String) -> void:
	key = own_key
	size = def.size_cells()
	var inner: Rect2 = Rect2(def.inner())
	var place: Callable = func(pair: Array) -> Vector2:
		var at: Vector2 = Vector2(pair[0] as float, pair[1] as float)
		if flip.contains("x"):
			at.x = inner.size.x - at.x
		if flip.contains("y"):
			at.y = inner.size.y - at.y
		return at + inner.position
	var line: Callable = func(pairs: Array) -> PackedVector2Array:
		var result: PackedVector2Array = []
		for pair: Array in pairs:
			result.append(place.call(pair) as Vector2)
		return result
	var kinds: Dictionary = def.drawn["roads"]
	for index: int in open.length():
		if open[index] == "1":
			var road: Dictionary = data["roads"][index]
			var kind: Dictionary = kinds[road["kind"]]
			var at: PackedVector2Array = line.call(road["at"] as Array)
			var smooth: bool = road.get("smooth", true)
			(
				roads
				. append(
					{
						"kind": StringName(road["kind"] as String),
						"at": smoothed(at) if smooth else at,
						"width": kind["width"] as float,
						"verge": kind.get("verge", 0.0) as float,
					}
				)
			)
	for water: Dictionary in data.get("water", []):
		waters.append(
			{"at": smoothed(line.call(water["at"] as Array)), "width": water["width"] as float}
		)
	for ground: Dictionary in data.get("grounds", []):
		grounds.append({"yard": ground["yard"], "shape": line.call(ground["shape"] as Array)})
	for fence: Dictionary in data.get("fences", []):
		var ends: PackedVector2Array = line.call(fence["at"] as Array)
		var from: Vector2i = Vector2i(ends[0].min(ends[1]))
		var to: Vector2i = Vector2i(ends[0].max(ends[1]))
		fences.append(
			{"asset": fence["asset"], "from": from, "to": to, "share": fence.get("share", 1.0)}
		)
	var named: Dictionary = data.get("spots", {})
	for id: String in named:
		var spot: Dictionary = named[id]
		var anchor: Array = spot["anchor"]
		spots[StringName(id)] = {
			"anchor": Vector2i(anchor[0] as int, anchor[1] as int),
			"at": line.call(spot["at"] as Array),
		}
	lots = line.call(data.get("lots", []) as Array)
	_paint_surface()
	_sum_up(def)


## Rounds the corners of a line and keeps its ends.
static func smoothed(at: PackedVector2Array) -> PackedVector2Array:
	var line: PackedVector2Array = at
	for _round: int in SMOOTHINGS:
		var next: PackedVector2Array = [line[0]]
		for index: int in line.size() - 1:
			if index > 0:
				next.append(line[index].lerp(line[index + 1], 0.25))
			if index < line.size() - 2:
				next.append(line[index].lerp(line[index + 1], 0.75))
		next.append(line[-1])
		line = next
	return line


## Points along a line at equal distances, each {at, heading}. The heading is in radians.
static func steps_along(line: PackedVector2Array, every: float, first: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var next: float = first
	for index: int in line.size() - 1:
		var piece: Vector2 = line[index + 1] - line[index]
		var length: float = piece.length()
		while next < length:
			result.append({"at": line[index] + piece * (next / length), "heading": piece.angle()})
			next += every
		next -= length
	return result


## Points along the roads where a house may stand, each {at, heading, half}.
func fronts(def: RegionDef) -> Array[Dictionary]:
	if _fronts.is_empty():
		for road: Dictionary in roads:
			var kind: Dictionary = def.drawn["roads"][String(road["kind"] as StringName)]
			if kind.get("houses", true):
				var steps: Array[Dictionary] = steps_along(
					road["at"] as PackedVector2Array, 2.0, 1.0
				)
				for step: Dictionary in steps:
					step["half"] = (road["width"] as float) / 2.0
				_fronts.append_array(steps)
	return _fronts


func has_road_at(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell) and surface[cell.y * size.x + cell.x] == 2


func heading(cell: Vector2i) -> float:
	return deg_to_rad(heading_of[cell.y * size.x + cell.x] * HEADING_STEP)


## Whether a rectangle is all land, without roads, water or the wild edge.
func is_land(area: Rect2i) -> bool:
	if not Rect2i(Vector2i.ZERO, size).encloses(area):
		return false
	var wide: int = size.x + 1
	var top: int = area.position.y * wide
	var bottom: int = area.end.y * wide
	return (
		(
			_sums[bottom + area.end.x]
			- _sums[bottom + area.position.x]
			- _sums[top + area.end.x]
			+ _sums[top + area.position.x]
		)
		== 0
	)


# --- From lines to cells


func _paint_surface() -> void:
	road_of.resize(size.x * size.y)
	road_of.fill(NO_ROAD)
	heading_of.resize(size.x * size.y)
	surface.resize(size.x * size.y)
	edge_of.resize(size.x * size.y)
	edge_of.fill(FAR)
	beside.resize(size.x * size.y)
	beside.fill(NO_ROAD)
	for water: Dictionary in waters:
		_paint_line(water["at"] as PackedVector2Array, (water["width"] as float) / 2.0, 3, NO_ROAD)
	# All pavements first, so that none runs across a street.
	for index: int in roads.size():
		var road: Dictionary = roads[index]
		if (road["verge"] as float) > 0.0:
			_paint_line(road["at"] as PackedVector2Array, (road["width"] as float) / 2.0, 1, index)
	for index: int in roads.size():
		var road: Dictionary = roads[index]
		var half: float = (road["width"] as float) / 2.0 - (road["verge"] as float)
		_paint_line(road["at"] as PackedVector2Array, half, 2, index)


func _paint_line(line: PackedVector2Array, half: float, kind: int, road: int) -> void:
	var is_road: bool = kind == 2
	var span: float = half + (FAR if is_road else 0.0)
	var reach: float = half * half
	for index: int in line.size() - 1:
		var a: Vector2 = line[index]
		var b: Vector2 = line[index + 1]
		var piece: Vector2 = b - a
		var over: float = maxf(piece.length_squared(), 0.001)
		var turn: int = roundi(fposmod(rad_to_deg(piece.angle()), 360.0) / HEADING_STEP)
		var low: Vector2i = Vector2i((a.min(b) - Vector2.ONE * span).floor()).maxi(0)
		var high: Vector2i = Vector2i((a.max(b) + Vector2.ONE * span).ceil()).min(size)
		for y: int in range(low.y, high.y):
			for x: int in range(low.x, high.x):
				var off: Vector2 = Vector2(x + 0.5, y + 0.5) - a
				var along: float = clampf(off.dot(piece) / over, 0.0, 1.0)
				var distance: float = (off - piece * along).length_squared()
				var cell: int = y * size.x + x
				if is_road and distance < span * span:
					var edge: float = sqrt(distance) - half
					if edge < edge_of[cell]:
						edge_of[cell] = edge
						beside[cell] = road
				if distance < reach:
					surface[cell] = kind
					road_of[cell] = road
					heading_of[cell] = turn % 240


func _sum_up(def: RegionDef) -> void:
	var land: Rect2i = def.inner()
	var wide: int = size.x + 1
	_sums.resize(wide * (size.y + 1))
	for y: int in size.y:
		var row: int = 0
		for x: int in size.x:
			var is_free: bool = surface[y * size.x + x] == 0 and land.has_point(Vector2i(x, y))
			row += 0 if is_free else 1
			_sums[(y + 1) * wide + x + 1] = _sums[y * wide + x + 1] + row
