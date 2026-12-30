class_name RegionSiting
extends RefCounted
## Finds room for the places of a region with a drawn ground plan. Houses stand along the roads
## with an exit towards them, some places have spots of their own in the drawing, and scenes
## fill what is left over.

const TRIES: int = 240
## For this share of the tries only a front with an exit counts.
const FACING_SHARE: float = 0.6
const SCENE_TRIES: int = 30
## Free cells between two places, and around a scene.
const GAP: int = 3
const SCENE_GAP: int = 4
## How far the front of a place may be from the pavement.
const SETBACKS: Array[int] = [1, 2, 3, 5, 8]
## A scene farther than this from everything gains nothing by being even farther.
const LONELY_M: float = 60.0

var _plan: RegionPlan = null
var _drawing: RegionDrawing = null
var _random: RandomNumberGenerator = null
## Ground that scenes must leave free, because something passes over it.
var _kept: Array[Rect2i] = []
## Asks whether a place may stand on a group of blocks: (ID, blocks, zone) -> bool.
var _allows: Callable = Callable()


func _init(plan: RegionPlan, random: RandomNumberGenerator, allows: Callable) -> void:
	_plan = plan
	_drawing = plan.drawing
	_random = random
	_allows = allows


## Where a place can stand, or an empty rectangle.
func find(info: RegionPlaceInfo, zone: String) -> Rect2i:
	if _drawing.spots.has(info.id):
		return _on_a_spot(info, zone)
	if not _drawing.lots.is_empty():
		return _on_a_lot(info, zone)
	for index: int in TRIES:
		# Rather with the back to the road than not at all. The path then leads around.
		var area: Rect2i = _by_the_road(info, index < TRIES * FACING_SHARE)
		if area.has_area() and _allows.call(info.id, _plan.def.blocks_under(area), zone) as bool:
			return area
	return Rect2i()


func _on_a_spot(info: RegionPlaceInfo, zone: String) -> Rect2i:
	var spot: Dictionary = _drawing.spots[info.id]
	var free: Array[Rect2i] = []
	for at: Vector2 in spot["at"]:
		var area: Rect2i = Rect2i(Vector2i(at) - (spot["anchor"] as Vector2i), info.size)
		if (
			_is_clear(area, GAP) and _allows.call(info.id, _plan.def.blocks_under(area), zone)
			as bool
		):
			free.append(area)
	return Rect2i() if free.is_empty() else free[_random.randi_range(0, free.size() - 1)]


func _on_a_lot(info: RegionPlaceInfo, zone: String) -> Rect2i:
	var free: Array[Rect2i] = []
	for middle: Vector2 in _drawing.lots:
		var area: Rect2i = Rect2i(Vector2i(middle) - Vector2i(info.size / 2.0), info.size)
		if (
			(
				_drawing.is_land(area.grow(1))
				and _is_clear(area, GAP)
				and _allows.call(info.id, _plan.def.blocks_under(area), zone)
			)
			as bool
		):
			free.append(area)
	if free.is_empty():
		return Rect2i()
	if not _plan.def.roofways.is_empty():
		free = _joining_most(info, free)
	return free[_random.randi_range(0, free.size() - 1)]


## The lots where a place leaves the fewest roofs on their own. Without this, most layouts of a
## town with roofways would have to be thrown away.
func _joining_most(info: RegionPlaceInfo, free: Array[Rect2i]) -> Array[Rect2i]:
	var place: RegionPlace = RegionPlace.new()
	place.location_id = info.id
	place.size = info.size
	var result: Array[Rect2i] = []
	var fewest: int = _plan.places.size() + 1
	_plan.places.append(place)
	for area: Rect2i in free:
		place.cell = area.position
		var alone: int = RegionRoofways.cut_off(_plan).size()
		if alone < fewest:
			fewest = alone
			result.clear()
		if alone == fewest:
			result.append(area)
	_plan.places.pop_back()
	return result


func _by_the_road(info: RegionPlaceInfo, must_face: bool) -> Rect2i:
	var fronts: Array[Dictionary] = _drawing.fronts(_plan.def)
	var front: Dictionary = fronts[_random.randi_range(0, fronts.size() - 1)]
	var side: float = 1.0 if _random.randf() < 0.5 else -1.0
	var away: Vector2 = Vector2.from_angle((front["heading"] as float) + side * PI / 2.0)
	# The corner of the place, measured from the point on the road that it stands before.
	var shift: Vector2i = -Vector2i(
		_random.randi_range(0, info.size.x - 1), _random.randi_range(0, info.size.y - 1)
	)
	if absf(away.x) > absf(away.y):
		shift.x = 0 if away.x > 0.0 else -info.size.x
	else:
		shift.y = 0 if away.y > 0.0 else -info.size.y
	if must_face:
		var exit: Vector2i = info.exits[_random.randi_range(0, info.exits.size() - 1)]
		if Vector2(info.side_of(exit)).dot(-away) < 0.7:
			return Rect2i()
		shift = -exit
	for setback: int in SETBACKS:
		var gate: Vector2 = (front["at"] as Vector2) + away * ((front["half"] as float) + setback)
		var area: Rect2i = Rect2i(Vector2i(gate) + shift, info.size)
		if _drawing.is_land(area.grow(1)) and _is_clear(area, GAP):
			return area
	return Rect2i()


func keep_free(areas: Array[Rect2i]) -> void:
	_kept = areas


## For something small beside or far from the roads. Prefers to be away from everything else.
func find_scene(info: RegionPlaceInfo, within: Callable = Callable()) -> Rect2i:
	var land: Rect2i = _plan.def.inner().grow(-SCENE_GAP * 2)
	var room: Vector2i = land.size - info.size
	var best: Rect2i = Rect2i()
	var best_distance: float = 0.0
	for _try: int in SCENE_TRIES:
		var corner: Vector2i = Vector2i(
			_random.randi_range(0, room.x), _random.randi_range(0, room.y)
		)
		var area: Rect2i = Rect2i(land.position + corner, info.size)
		if within.is_valid() and not within.call(area) as bool:
			continue
		if not _drawing.is_land(area.grow(2)) or not _is_clear(area, SCENE_GAP):
			continue
		if _kept.any(func(kept: Rect2i) -> bool: return kept.intersects(area)):
			continue
		var distance: float = LONELY_M
		for place: RegionPlace in _plan.places:
			distance = minf(distance, _distance(place.area(), area))
		if distance > best_distance:
			best = area
			best_distance = distance
	return best


func _is_clear(area: Rect2i, gap: int) -> bool:
	var wide: Rect2i = area.grow(gap)
	return _plan.places.all(
		func(place: RegionPlace) -> bool: return not place.area().intersects(wide)
	)


static func _distance(a: Rect2i, b: Rect2i) -> float:
	var gap: Vector2i = (a.position - b.end).max(b.position - a.end).maxi(0)
	return Vector2(gap).length()
