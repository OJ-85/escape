class_name RegionGenerator
extends RefCounted
## Lays out a region from its rules and the seed of the run. The same seed always gives the
## same RegionPlan.
##
## Crossings are placed first, then landmarks from large to small, then sites. When something
## finds no room, the whole layout starts again with other numbers.

const ATTEMPTS: int = 60
const ZONE_ANY: String = "any"

var _def: RegionDef = null
var _random: RandomNumberGenerator = null
var _plan: RegionPlan = null
## Each is {a, b, least, most}: the distance in blocks that two places must keep.
var _rules: Array[Dictionary] = []


## Null, with an error, when the rules leave no room.
static func generate(def: RegionDef, run_seed: int) -> RegionPlan:
	for attempt: int in ATTEMPTS:
		var random: RandomNumberGenerator = random_for(run_seed, "%s/%d" % [def.id, attempt])
		var plan: RegionPlan = RegionGenerator.new(def, random)._try()
		if plan != null:
			return plan
	push_error("%s: no layout found for seed %d, its rules are too tight" % [def.id, run_seed])
	return null


## A generator that depends only on the seed and a name, on every platform.
static func random_for(run_seed: int, purpose: String) -> RandomNumberGenerator:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = ("%d:region/%s" % [run_seed, purpose]).sha256_buffer().decode_s64(0)
	return random


## The distance between two groups of blocks. Neighbours are 1 apart, also diagonally.
static func blocks_between(a: Rect2i, b: Rect2i) -> int:
	var gap_x: int = maxi(a.position.x - b.end.x, b.position.x - a.end.x) + 1
	var gap_y: int = maxi(a.position.y - b.end.y, b.position.y - a.end.y) + 1
	return maxi(maxi(gap_x, gap_y), 0)


func _init(def: RegionDef, random: RandomNumberGenerator) -> void:
	_def = def
	_random = random
	_plan = RegionPlan.new()
	_plan.def = def
	for entry: Dictionary in def.landmarks:
		for rule: Dictionary in entry.get("apart", []):
			_add_rule(entry, rule, true)
		for rule: Dictionary in entry.get("near", []):
			_add_rule(entry, rule, false)


func _add_rule(entry: Dictionary, rule: Dictionary, is_least: bool) -> void:
	var blocks: int = int(rule["blocks"] as float)
	(
		_rules
		. append(
			{
				"a": StringName(entry["location"] as String),
				"b": StringName(rule["from"] as String),
				"least": blocks if is_least else 0,
				"most": 1000 if is_least else blocks,
			}
		)
	)


func _try() -> RegionPlan:
	for entry: Dictionary in _def.crossings:
		if not _add(entry, RegionPlace.CROSSING, entry["side"] as String):
			return null
	for entry: Dictionary in _largest_first(_def.landmarks):
		if not _add(entry, RegionPlace.LANDMARK, entry.get("zone", ZONE_ANY) as String):
			return null
	if not _add_sites():
		return null
	if not RegionRoofways.cut_off(_plan).is_empty():
		return null
	_close_roads()
	return _plan


func _add_sites() -> bool:
	var least: int = int(_def.sites["min"] as float)
	var wanted: int = _random.randi_range(least, maxi(int(_def.sites["max"] as float), least))
	var pool: Array[Dictionary] = []
	for id: String in _def.sites["pool"]:
		pool.append({"location": id})
	while pool.size() > wanted:
		pool.remove_at(_random.randi_range(0, pool.size() - 1))
	var added: int = 0
	for entry: Dictionary in _largest_first(pool):
		if _add(entry, RegionPlace.SITE, ZONE_ANY):
			added += 1
	return added >= least


## Large places need several blocks in a row, so they choose before the grid fills up.
func _largest_first(entries: Array[Dictionary]) -> Array[Dictionary]:
	var sorted: Array[Dictionary] = entries.duplicate()
	var blocks_of: Callable = func(entry: Dictionary) -> int:
		var needed: Vector2i = _def.blocks_for(_info(entry).size)
		return needed.x * needed.y
	sorted.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var size_a: int = blocks_of.call(a)
			var size_b: int = blocks_of.call(b)
			# The name breaks ties, because this sort does not keep the order of equals.
			return size_a > size_b if size_a != size_b else str(a["location"]) < str(b["location"])
	)
	return sorted


func _info(entry: Dictionary) -> RegionPlaceInfo:
	return RegionPlaceInfo.of(StringName(entry["location"] as String))


func _add(entry: Dictionary, kind: StringName, zone: String) -> bool:
	var info: RegionPlaceInfo = _info(entry)
	if info == null:
		return false
	var needed: Vector2i = _def.blocks_for(info.size)
	var choices: Array[Rect2i] = []
	for y: int in _def.blocks.y - needed.y + 1:
		for x: int in _def.blocks.x - needed.x + 1:
			var group: Rect2i = Rect2i(Vector2i(x, y), needed)
			var fits: bool = (
				_is_on_side(group, zone)
				if kind == RegionPlace.CROSSING
				else _is_in_zone(group, zone)
			)
			if fits and _plan.is_free(group) and _keeps_rules(info.id, group):
				choices.append(group)
	if choices.is_empty():
		return false
	var place: RegionPlace = RegionPlace.new()
	place.location_id = info.id
	place.kind = kind
	place.size = info.size
	place.blocks = choices[_random.randi_range(0, choices.size() - 1)]
	var area: Rect2i = _def.block_area(place.blocks)
	var spare: Vector2i = area.size - place.size
	place.cell = (
		area.position + Vector2i(_random.randi_range(0, spare.x), _random.randi_range(0, spare.y))
	)
	if kind == RegionPlace.CROSSING:
		_push_to_edge(place, zone)
	_plan.places.append(place)
	return true


## A bridge or a tunnel starts at the very edge, across the outer road.
func _push_to_edge(place: RegionPlace, side: String) -> void:
	var inner: Rect2i = _def.inner()
	match side:
		"north":
			place.cell.y = inner.position.y
		"south":
			place.cell.y = inner.end.y - place.size.y
		"west":
			place.cell.x = inner.position.x
		"east":
			place.cell.x = inner.end.x - place.size.x


func _is_on_side(group: Rect2i, side: String) -> bool:
	match side:
		"north":
			return group.position.y == 0
		"south":
			return group.end.y == _def.blocks.y
		"west":
			return group.position.x == 0
	return group.end.x == _def.blocks.x


func _is_in_zone(group: Rect2i, zone: String) -> bool:
	var edge: bool = ["north", "south", "west", "east"].any(
		func(side: String) -> bool: return _is_on_side(group, side)
	)
	# Twice the distance from the middle, so that it stays a whole number.
	var off_centre: Vector2i = group.position * 2 + group.size - _def.blocks
	match zone:
		"centre":
			# A grid that is too narrow has no block that is not at the edge.
			return not edge or mini(_def.blocks.x, _def.blocks.y) < 3
		"edge":
			return edge
		"north":
			return off_centre.y <= 0
		"south":
			return off_centre.y >= 0
		"west":
			return off_centre.x <= 0
		"east":
			return off_centre.x >= 0
	return true


## A rule counts once both places are there, whichever of them came first.
func _keeps_rules(id: StringName, group: Rect2i) -> bool:
	for rule: Dictionary in _rules:
		if id != rule["a"] and id != rule["b"]:
			continue
		var other: RegionPlace = _plan.place(rule["b"] if id == rule["a"] else rule["a"])
		if other == null:
			continue
		var blocks: int = blocks_between(group, other.blocks)
		if blocks < (rule["least"] as int) or blocks > (rule["most"] as int):
			return false
	return true


## Only between two empty blocks, so every place keeps its roads.
func _close_roads() -> void:
	var share: float = _def.roads.get("closed_share", 0.0)
	for y: int in _def.blocks.y:
		for x: int in _def.blocks.x:
			for axis: int in 2:
				var after: Vector2i = Vector2i(x, y)
				var before: Vector2i = after - (Vector2i.RIGHT if axis == 0 else Vector2i.DOWN)
				if before.x < 0 or before.y < 0 or _random.randf() >= share:
					continue
				if _plan.place_at_block(after) == null and _plan.place_at_block(before) == null:
					_plan.closed.append(Vector3i(x, y, axis))
