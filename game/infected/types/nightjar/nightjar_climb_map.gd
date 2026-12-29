class_name NightjarClimbMap
extends RefCounted
## Where a climber can change between streets and roofs of a location, and which way leads to
## a target. Areas are connected cells of one level; links join areas.

const META: StringName = &"nightjar_climb_map"
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
## The longest leap from roof to roof, in cells from where it starts to where it lands.
const LEAP_CELLS: int = 9
const NO_AREA: int = 0


class Link:
	extends RefCounted
	var from: Vector2i = Vector2i.ZERO
	var to: Vector2i = Vector2i.ZERO
	var from_level: Layers.Level = Layers.Level.STREET
	var to_level: Layers.Level = Layers.Level.STREET
	var to_area: int = NO_AREA


var location: MapLocation = null
var grid: NightMapGrid = null
## The largest area on the street. Other locations are reached through it.
var outdoors: int = NO_AREA

## Area of every cell by level.
var _areas: Array[PackedInt32Array] = []
var _links: Dictionary[int, Array] = {}
## Links still needed to get from an area to a target area, by target.
var _hops: Dictionary[int, Dictionary] = {}


## Built once for each location, on first use.
static func of(place: MapLocation) -> NightjarClimbMap:
	if not place.has_meta(META):
		place.set_meta(META, NightjarClimbMap.new(place))
	return place.get_meta(META) as NightjarClimbMap


func _init(place: MapLocation) -> void:
	location = place
	grid = NightMapGrid.of(place)
	_find_areas()
	for y: int in grid.size.y:
		for x: int in grid.size.x:
			if grid.is_open(Vector2i(x, y), Layers.Level.ROOF):
				_add_links_from_roof(Vector2i(x, y))
	for each: MapLocation in grid.places:
		for marker: MapMarker in each.markers(&"link"):
			if marker.text("kind") != "zipline":
				var to: Layers.Level = Layers.level_from_name(
					StringName(marker.text("to", "street"))
				)
				var cell: Vector2i = grid.offset_of(each) + marker.cell
				_add_link(cell, marker.level, cell, to)


func area_at(at: Vector2, level: Layers.Level) -> int:
	return _area(location.world_to_cell(at), level)


func links_from(area: int) -> Array:
	return _links.get(area, [])


## The next climb or leap on the way to a target, or null when walking is all that is left or
## no way is known.
func next_link(
	at: Vector2, level: Layers.Level, target: Vector2, target_level: Layers.Level
) -> Link:
	# Somebody on the head of a ladder or against a wall stands in a cell that is not open.
	var here: int = area_at(settle(at, level), level)
	var goal: int = outdoors
	if location.bounds().has_point(target):
		goal = area_at(settle(target, target_level), target_level)
	if here == goal or here == NO_AREA or goal == NO_AREA:
		return null
	var hops: Dictionary = _hops_to(goal)
	if not hops.has(here):
		return null
	var best: Link = null
	var best_cost: float = INF
	for link: Link in links_from(here):
		if (hops.get(link.to_area, INF) as float) >= (hops[here] as float):
			continue
		var cost: float = at.distance_to(location.cell_to_world(link.from))
		cost += target.distance_to(location.cell_to_world(link.to))
		if cost < best_cost:
			best = link
			best_cost = cost
	return best


## The middle of the open cell nearest to a point.
func settle(at: Vector2, level: Layers.Level) -> Vector2:
	var centre: Vector2i = location.world_to_cell(at)
	for reach: int in 5:
		for y: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				var cell: Vector2i = centre + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == reach and grid.is_open(cell, level):
					return at if reach == 0 else location.cell_to_world(cell)
	return at


## Works on plain indices, because a whole region has hundreds of thousands of cells.
func _find_areas() -> void:
	var next: int = NO_AREA + 1
	var largest: int = 0
	for level: Layers.Level in [Layers.Level.BELOW, Layers.Level.STREET, Layers.Level.ROOF]:
		var open: PackedByteArray = grid.cells_of(level)
		var cells: PackedInt32Array = []
		cells.resize(open.size())
		var start: int = open.find(1)
		while start >= 0:
			if cells[start] == NO_AREA:
				var count: int = _flood(start, open, cells, next)
				if level == Layers.Level.STREET and count > largest:
					largest = count
					outdoors = next
				next += 1
			start = open.find(1, start + 1)
		_areas.append(cells)


func _flood(start: int, open: PackedByteArray, cells: PackedInt32Array, area: int) -> int:
	var width: int = grid.size.x
	var size: int = open.size()
	var queue: PackedInt32Array = [start]
	cells[start] = area
	var head: int = 0
	while head < queue.size():
		var cell: int = queue[head]
		head += 1
		var column: int = cell % width
		if column + 1 < width and open[cell + 1] == 1 and cells[cell + 1] == NO_AREA:
			cells[cell + 1] = area
			queue.append(cell + 1)
		if column > 0 and open[cell - 1] == 1 and cells[cell - 1] == NO_AREA:
			cells[cell - 1] = area
			queue.append(cell - 1)
		if cell + width < size and open[cell + width] == 1 and cells[cell + width] == NO_AREA:
			cells[cell + width] = area
			queue.append(cell + width)
		if cell >= width and open[cell - width] == 1 and cells[cell - width] == NO_AREA:
			cells[cell - width] = area
			queue.append(cell - width)
	return queue.size()


func _add_links_from_roof(roof: Vector2i) -> void:
	for side: Vector2i in SIDES:
		if grid.is_open(roof + side, Layers.Level.ROOF):
			continue
		# Over the wall and down its other side, or up the same way.
		var street: Vector2i = roof + side * 2
		if (
			grid.is_open(street, Layers.Level.STREET)
			and not grid.is_open(street, Layers.Level.ROOF)
		):
			_add_link(roof, Layers.Level.ROOF, street, Layers.Level.STREET)
			_add_link(street, Layers.Level.STREET, roof, Layers.Level.ROOF)
		for length: int in range(2, LEAP_CELLS + 1):
			var landing: Vector2i = roof + side * length
			if grid.is_open(landing, Layers.Level.ROOF):
				if _area(landing, Layers.Level.ROOF) != _area(roof, Layers.Level.ROOF):
					_add_link(roof, Layers.Level.ROOF, landing, Layers.Level.ROOF)
				break


func _add_link(
	from: Vector2i, from_level: Layers.Level, to: Vector2i, to_level: Layers.Level
) -> void:
	var area: int = _area(from, from_level)
	var link: Link = Link.new()
	link.from = from
	link.to = to
	link.from_level = from_level
	link.to_level = to_level
	link.to_area = _area(to, to_level)
	if area == NO_AREA or link.to_area == NO_AREA:
		return
	if not _links.has(area):
		_links[area] = []
	_links[area].append(link)


func _hops_to(goal: int) -> Dictionary:
	if _hops.has(goal):
		return _hops[goal]
	# Links lead both ways, so counting from the target gives the same numbers.
	var hops: Dictionary = {goal: 0.0}
	var queue: Array[int] = [goal]
	while not queue.is_empty():
		var area: int = queue.pop_front()
		for link: Link in links_from(area):
			if not hops.has(link.to_area):
				hops[link.to_area] = (hops[area] as float) + 1.0
				queue.append(link.to_area)
	_hops[goal] = hops
	return hops


func _area(cell: Vector2i, level: Layers.Level) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= grid.size.x or cell.y >= grid.size.y:
		return NO_AREA
	return _areas[level][cell.y * grid.size.x + cell.x]
