class_name RegionPacks
extends RefCounted
## Packs of infected that stand on the roads of a region, awake also by day. They make a run
## across the region a risk, because the shortest way leads past some of them. Every morning they
## have moved. RegionCrowd turns them into characters.

## A new run starts with room around it.
const CALM_M: float = 60.0
const TRIES: int = 40

## Each is {cell, members, at_night}. Members are the indices of the types that are left, and
## `at_night` says that they only come out in the dark.
var packs: Array[Dictionary] = []
var types: Array[StringName] = []

var _fill: RegionFill = null
var _rules: Dictionary = {}
var _day: int = 0
var _on_the_way: Array[Vector2i] = []


func _init(fill: RegionFill) -> void:
	_fill = fill
	_rules = fill.plan.def.population.get("packs", {})
	for id: String in _rules.get("members", {}):
		types.append(StringName(id))


## Deals the packs of a day. The same day of a run always has the same ones.
func deal(run_seed: int, day: int) -> void:
	_day = day
	packs.clear()
	if types.is_empty() or _fill.road_pieces.is_empty():
		return
	var random: RandomNumberGenerator = RegionGenerator.random_for(
		run_seed, "%s/packs/%d" % [_fill.plan.def.id, day]
	)
	var home: Vector2 = _fill.plan.start_cell()
	var last_piece: int = _fill.road_pieces.size() - 1
	if _on_the_way.is_empty():
		_on_the_way = _cells_on_the_way()
	var count: int = int(_rules["count"] as float)
	var more: int = int(_rules.get("more_at_night", 0.0) as float)
	var blocking: int = int(_rules.get("on_the_way", 0.0) as float)
	for index: int in count + more:
		var is_dark: bool = index >= count
		var is_blocking: bool = (index < blocking or is_dark) and not _on_the_way.is_empty()
		for _round: int in TRIES:
			var cell: Vector2i = (
				_on_the_way[random.randi_range(0, _on_the_way.size() - 1)]
				if is_blocking
				else _fill.road_pieces[random.randi_range(0, last_piece)].get_center()
			)
			if home.distance_to(cell) > CALM_M and _is_apart(cell, is_dark):
				packs.append({"cell": cell, "members": _members(random), "at_night": is_dark})
				break


## The shortest ways from the start to the crossings, as one list.
func _cells_on_the_way() -> Array[Vector2i]:
	var wide: int = _fill.size.x
	var start: Vector2i = _fill.plan.start_cell()
	var from: PackedInt32Array = []
	from.resize(_fill.cells.size())
	from.fill(-1)
	var queue: PackedInt32Array = [start.y * wide + start.x]
	from[queue[0]] = queue[0]
	var at: int = 0
	while at < queue.size():
		var index: int = queue[at]
		at += 1
		for step: int in [-1, 1, -wide, wide]:
			if from[index + step] < 0 and RegionFill.is_walkable_kind(_fill.cells[index + step]):
				from[index + step] = index
				queue.append(index + step)
	var ways: Array[Vector2i] = []
	for entry: Dictionary in _fill.plan.def.crossings:
		var goal: Vector2i = _fill.plan.crossing_cell(StringName(entry["id"] as String))
		var index: int = goal.y * wide + goal.x
		while from[index] >= 0 and from[index] != index:
			ways.append(Vector2i(index % wide, floori(index / float(wide))))
			index = from[index]
	return ways


## How many more of each there are at night, as indices of the types.
func night_members() -> Array[int]:
	var result: Array[int] = []
	var more: Dictionary = _rules.get("at_night", {})
	for type: int in types.size():
		for _one: int in int(more.get(String(types[type]), 0.0) as float):
			result.append(type)
	return result


func _is_apart(cell: Vector2i, is_dark: bool) -> bool:
	var least: float = _rules["apart_m"]
	if is_dark:
		least /= 2.0
	return packs.all(
		func(pack: Dictionary) -> bool:
			return Vector2(pack["cell"] as Vector2i).distance_to(cell) >= least
	)


func _members(random: RandomNumberGenerator) -> Array[int]:
	var result: Array[int] = []
	for type: int in types.size():
		var span: Array = _rules["members"][String(types[type])]
		for _one: int in random.randi_range(int(span[0] as float), int(span[1] as float)):
			result.append(type)
	return result


## Takes the packs that stand between two distances from a point, in cells.
func take_near(at: Vector2, nearest: float, farthest: float, is_dark: bool) -> Array[Dictionary]:
	var taken: Array[Dictionary] = packs.filter(
		func(pack: Dictionary) -> bool:
			var distance: float = at.distance_to(pack["cell"] as Vector2i)
			return (
				distance >= nearest and distance <= farthest and (is_dark or not pack["at_night"])
			)
	)
	for pack: Dictionary in taken:
		packs.erase(pack)
	return taken


## Members that were left behind wait where they are.
func put_back(cell: Vector2i, type: StringName) -> void:
	for pack: Dictionary in packs:
		if (pack["cell"] as Vector2i).distance_to(cell) < 12.0:
			(pack["members"] as Array[int]).append(types.find(type))
			return
	var members: Array[int] = [types.find(type)]
	packs.append({"cell": cell, "members": members, "at_night": false})


## In the dark they keep up with somebody who runs, so running is no way out.
func speed_scale(sunlight: float) -> float:
	return lerpf(_rules.get("night_speed", 1.0) as float, 1.0, sunlight)


## How far away they hear somebody run.
func hearing_m(sunlight: float) -> float:
	var reach: Dictionary = _rules.get("hear_runner_m", {})
	return lerpf(reach.get("night", 0.0) as float, reach.get("day", 0.0) as float, sunlight)


func save_state() -> Dictionary:
	var saved: Array[Array] = []
	for pack: Dictionary in packs:
		var cell: Vector2i = pack["cell"]
		saved.append([cell.x, cell.y, pack["members"], pack["at_night"]])
	return {"day": _day, "packs": saved}


## False when nothing was saved, as in runs from before there were packs.
func load_state(state: Dictionary) -> bool:
	if not state.has("packs"):
		return false
	_day = int(state["day"] as float)
	packs.clear()
	for saved: Array in state["packs"]:
		var members: Array[int] = []
		for type: Variant in saved[2]:
			if int(type as float) < types.size():
				members.append(int(type as float))
		(
			packs
			. append(
				{
					"cell": Vector2i(int(saved[0] as float), int(saved[1] as float)),
					"members": members,
					"at_night": saved[3],
				}
			)
		)
	return true
