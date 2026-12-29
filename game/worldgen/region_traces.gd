class_name RegionTraces
extends RefCounted
## What is left of what happened in a region: the dead, dried blood, broken barricades, nests.
## Small scenes from content/tuning/traces.json lie on the ground of a finished RegionFill, in
## the open, at doors, along walls and under windows, and are denser around dens.
##
## They lie flat and block nothing. They have a stream of their own, so nothing else of a region
## changes with them, and they follow from the seed, so they are never saved.

const TRIES: int = 8
const ASSET: String = "sprite.traces.%s"
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var _scenes: Array[Dictionary] = []
var _fill: RegionFill = null
var _tuning: TuningTable = Content.tuning(&"traces")
var _random: RandomNumberGenerator = null
var _rules: Dictionary = {}
var _dens: Array[Vector2] = []
var _halves: Dictionary[String, float] = {}


func _init(fill: RegionFill, run_seed: int) -> void:
	_fill = fill
	_random = RegionGenerator.random_for(run_seed, "%s/traces" % fill.plan.def.id)
	var region: String = String(fill.plan.def.id).get_slice(".", 1)
	_rules = _tuning.table("regions").get(region, {})
	for place: RegionPlace in fill.plan.places:
		if place.info().is_den:
			_dens.append(Vector2(place.area().get_center()))


## Adds the things to the props of the fill, and returns the scenes they belong to.
func lay() -> Array[Dictionary]:
	# Regions of tests have no rules of their own.
	if _rules.is_empty():
		return _scenes
	_lay_open()
	for place: RegionPlace in _fill.plan.places:
		if not _is_quiet(place):
			_lay_in(place)
	return _scenes


func _lay_open() -> void:
	var area: Rect2i = _fill.plan.def.inner()
	var most: float = maxf(_tuning.number("near_den_times"), _tuning.number("condition_times"))
	var per_hectare: float = _rules["open_per_hectare"] as float * most
	for _index: int in roundi(area.get_area() * per_hectare / 10000.0):
		var cell: Vector2i = (
			area.position
			+ Vector2i(
				_random.randi_range(0, area.size.x - 1), _random.randi_range(0, area.size.y - 1)
			)
		)
		var angle: float = _random.randf_range(0.0, 360.0)
		if _random.randf() < _times_at(cell) / most:
			_try(&"open", cell, angle, RegionFill.Cell.OPEN)


func _lay_in(place: RegionPlace) -> void:
	var info: RegionPlaceInfo = place.info()
	var times: float = _times_at(place.area().get_center())
	var rooms: Array[Rect2i] = _rooms(info)
	for door: Vector2i in _cells(info, &"door"):
		var way: Vector2i = _way_out(info, rooms, door)
		if way != Vector2i.ZERO and _random.randf() < (_rules["door_share"] as float) * times:
			_try(&"door", place.cell + door, _degrees(way), RegionFill.Cell.PLACE_OPEN)
	for room: Rect2i in rooms:
		for window: Vector2i in _cells(info, &"window"):
			for side: Vector2i in SIDES:
				if room.has_point(window + side) and not room.has_point(window):
					if _random.randf() < (_rules["nest_share"] as float) * times:
						var at: Vector2i = place.cell + window + side
						_try(&"nest", at, _degrees(side), RegionFill.Cell.PLACE_OPEN)
		# A hall has room for more than a bedroom.
		var chance: float = (_rules["wall_per_room"] as float) * times * room.get_area() / 60.0
		for _index: int in floori(minf(chance, 4.0) + _random.randf()):
			_lay_along_wall(place, room)


func _lay_along_wall(place: RegionPlace, room: Rect2i) -> void:
	for _try_index: int in TRIES:
		var side: Vector2i = SIDES[_random.randi_range(0, 3)]
		var cell: Vector2i = (
			room.position
			+ Vector2i(
				_random.randi_range(0, room.size.x - 1), _random.randi_range(0, room.size.y - 1)
			)
		)
		if not _is_wall(place.info(), cell - side):
			continue
		if _try(&"wall", place.cell + cell, _degrees(side), RegionFill.Cell.PLACE_OPEN):
			return


## Lays one scene of a kind if all of it finds free ground. `angle` turns its x axis.
func _try(kind: StringName, cell: Vector2i, angle: float, ground: RegionFill.Cell) -> bool:
	var apart: float = _tuning.number("apart_m") * (1.0 if kind == &"open" else 0.6)
	for other: Dictionary in _scenes:
		if Vector2(other["cell"] as Vector2i).distance_to(cell) < apart:
			return false
	var scene: Dictionary = _pick(kind)
	var middle: Vector2 = Vector2(cell) + Vector2.ONE * 0.5
	# Along a wall or at a door the scene starts at the wall itself.
	if kind != &"open":
		middle -= Vector2.from_angle(deg_to_rad(angle)) * 0.5
	var props: Array[Dictionary] = []
	for thing: Array in scene["things"]:
		var asset: String = ASSET % thing[0]
		var place: Vector2 = Vector2(thing[1] as float, thing[2] as float)
		var at: Vector2 = middle + place.rotated(deg_to_rad(angle))
		var turned: float = angle + (thing[3] as float)
		if not _is_free(asset, at, turned, ground):
			return false
		var home: Vector2i = Vector2i(at.floor())
		(
			props
			. append(
				{
					"cell": home,
					"asset": asset,
					"angle": turned,
					"offset": at - Vector2(home) - Vector2.ONE * 0.5,
				}
			)
		)
	_fill.props.append_array(props)
	_scenes.append({"id": StringName(scene["id"] as String), "kind": kind, "cell": cell})
	return true


func _pick(kind: StringName) -> Dictionary:
	var choices: Array = _tuning.table("scenes")[String(kind)]
	var total: float = 0.0
	for scene: Dictionary in choices:
		total += scene["weight"] as float
	var luck: float = _random.randf() * total
	for scene: Dictionary in choices:
		luck -= scene["weight"] as float
		if luck < 0.0:
			return scene
	return choices.back()


## Looks along the middle line of the picture. Its ragged edge may touch what stands beside it.
func _is_free(asset: String, at: Vector2, angle: float, ground: RegionFill.Cell) -> bool:
	# Nothing holds the pictures yet, so each look at one would load it from the disk again.
	if not _halves.has(asset):
		var width: float = Assets.texture(StringName(asset)).get_width() * Units.ART_SCALE
		_halves[asset] = width / Units.PER_METRE * 0.42
	var along: Vector2 = Vector2.from_angle(deg_to_rad(angle)) * _halves[asset]
	for step: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var cell: Vector2i = Vector2i((at + along * step).floor())
		if not Rect2i(Vector2i.ZERO, _fill.size).has_point(cell):
			return false
		if _fill.cell_kind(cell) != ground or _is_taken(cell, ground):
			return false
	return true


## Things of a place that must stay in sight, or that somebody uses.
func _is_taken(cell: Vector2i, ground: RegionFill.Cell) -> bool:
	if ground == RegionFill.Cell.OPEN:
		return false
	for place: RegionPlace in _fill.plan.places:
		if place.area().has_point(cell):
			return place.info().things.has(cell - place.cell)
	return false


func _is_quiet(place: RegionPlace) -> bool:
	for tag: String in _tuning.table("quiet")["tags"]:
		if place.info().tags.has(tag):
			return true
	return false


## How much more there is here than elsewhere.
func _times_at(cell: Vector2i) -> float:
	var times: float = 1.0
	var condition: Dictionary = _fill.plan.condition
	if not condition.is_empty():
		var off: Vector2 = Vector2(cell - (condition["cell"] as Vector2i))
		if off.length() < (condition["radius"] as float):
			times = _tuning.number("condition_times")
	for den: Vector2 in _dens:
		if den.distance_to(cell) < _tuning.number("near_den_m"):
			times = maxf(times, _tuning.number("near_den_times"))
	return times


static func _cells(info: RegionPlaceInfo, type: StringName) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for data: Dictionary in info.on_street.get(type, []):
		cells.append(data["cell"] as Vector2i)
	return cells


static func _rooms(info: RegionPlaceInfo) -> Array[Rect2i]:
	var rooms: Array[Rect2i] = []
	for data: Dictionary in info.on_street.get(&"room", []):
		var size: PackedStringArray = ((data["props"] as Dictionary)["size"] as String).split("x")
		rooms.append(Rect2i(data["cell"] as Vector2i, Vector2i(int(size[0]), int(size[1]))))
	return rooms


## The direction that leads out of the house through a door, or none for a door between rooms.
static func _way_out(info: RegionPlaceInfo, rooms: Array[Rect2i], door: Vector2i) -> Vector2i:
	for side: Vector2i in SIDES:
		var before: Vector2i = door + side
		var behind: Vector2i = door - side
		if not (_is_open(info, before) and _is_open(info, behind)):
			continue
		var is_in: Callable = func(room: Rect2i, cell: Vector2i) -> bool:
			return room.has_point(cell)
		if rooms.any(is_in.bind(behind)) and not rooms.any(is_in.bind(before)):
			return side
	return Vector2i.ZERO


static func _is_open(info: RegionPlaceInfo, cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, info.size).has_point(cell) and info.is_open(cell)


static func _is_wall(info: RegionPlaceInfo, cell: Vector2i) -> bool:
	return info.walls.any(func(wall: Rect2) -> bool: return wall.has_point(Vector2(cell)))


static func _degrees(way: Vector2i) -> float:
	return rad_to_deg(Vector2(way).angle())
