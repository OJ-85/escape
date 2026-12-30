class_name RegionRoofways
extends RefCounted
## The ways from roof to roof across the streets of a region: catwalks, catwalks with a piece
## missing, and pairs of cables. Follows from the plan and the seed alone, so it is never saved.
##
## They join the roof ports of neighbouring places. Whatever the seed, every place with a port can
## be reached from every other one by roof. A place without ports takes no part.

enum Kind { CATWALK, BROKEN, CABLES }

const PORT: StringName = &"roof_port"
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
## Every port and every catwalk is this wide.
const WIDTH: int = 2
## Firm steps on both sides of a missing piece, enough to turn a corner and to land on.
const FIRM: int = 2
## On a drawn ground plan: the fewest cells between two roofs that are joined, so that a catwalk
## in the middle keeps a railing on both sides, and the longest way when the rules give none.
const LEAST_GAP: int = 4
const REACH: float = 48.0

## Cells of the catwalks, all outside the places.
var walk: Dictionary[Vector2i, bool] = {}
## Cells of the places that a catwalk leads to.
var landings: Dictionary[Vector2i, bool] = {}
## Cells around them that a character must not step into.
var gaps: Dictionary[Vector2i, bool] = {}
## Each is {from, to}, in cells of the region.
var cables: Array[Dictionary] = []
## Each is {a, b, kind}. `a` and `b` are indices into the places of the plan.
var links: Array[Dictionary] = []

var _plan: RegionPlan = null
var _random: RandomNumberGenerator = null
var _rules: Dictionary = {}


func _init(plan: RegionPlan, run_seed: int) -> void:
	_plan = plan
	_rules = plan.def.roofways
	if _rules.is_empty():
		return
	_random = RegionGenerator.random_for(run_seed, "%s/roofways" % plan.def.id)
	for pair: Dictionary in _choose(_pairs(plan)):
		_build(pair)
	_close_edges()


## The places whose roofs no way can reach from the first one, whatever the seed.
static func cut_off(plan: RegionPlan) -> Array[StringName]:
	var result: Array[StringName] = []
	if plan.def.roofways.is_empty():
		return result
	var groups: PackedInt32Array = _alone(plan.places.size())
	for pair: Dictionary in _pairs(plan):
		_join(groups, pair["a"] as int, pair["b"] as int)
	var home: int = -1
	for index: int in plan.places.size():
		if ports_of(plan.places[index]).is_empty():
			continue
		if home < 0:
			home = groups[index]
		elif groups[index] != home:
			result.append(plan.places[index].location_id)
	return result


## Runs of port cells along the edge of a place, each {side, cells}, in cells of the region.
static func ports_of(place: RegionPlace) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var cells: Array[Vector2i] = place.info().marker_cells(PORT)
	cells.sort()
	for side: Vector2i in SIDES:
		var along: Vector2i = Vector2i(absi(side.y), absi(side.x))
		var run: Array[Vector2i] = []
		for cell: Vector2i in cells:
			if side_of(cell, place.size) != side:
				continue
			if not run.is_empty() and cell != run[-1] - place.cell + along:
				result.append({"side": side, "cells": run})
				run = []
			run.append(place.cell + cell)
		if not run.is_empty():
			result.append({"side": side, "cells": run})
	return result


static func side_of(cell: Vector2i, size: Vector2i) -> Vector2i:
	if cell.x == 0:
		return Vector2i.LEFT
	if cell.x == size.x - 1:
		return Vector2i.RIGHT
	return Vector2i.UP if cell.y == 0 else Vector2i.DOWN


# --- Which roofs are joined


## The ground that a way between two roofs may need, whichever of them a run has.
static func corridors(plan: RegionPlan) -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	if not plan.def.roofways.is_empty():
		for pair: Dictionary in _pairs(plan):
			var from: Array = pair["from"]
			var to: Array = pair["to"]
			result.append_array(_stretches(from, to, pair["side"] as Vector2i))
	return result


## Every two places that face each other across one road, with their closest ports.
static func _pairs(plan: RegionPlan) -> Array[Dictionary]:
	if plan.drawing != null:
		return _pairs_in_reach(plan)
	var ports: Array[Array] = []
	for place: RegionPlace in plan.places:
		ports.append(ports_of(place))
	var result: Array[Dictionary] = []
	for a: int in plan.places.size():
		for b: int in plan.places.size():
			for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				if not _faces(plan.places[a].blocks, plan.places[b].blocks, side):
					continue
				var best: Dictionary = _closest(ports[a], ports[b], side)
				if not best.is_empty():
					best.merge({"a": a, "b": b, "side": side})
					result.append(best)
	return result


## On a drawn ground plan there are no blocks to compare. Two places are neighbours when a catwalk
## of bearable length can run between them without passing over a third one.
static func _pairs_in_reach(plan: RegionPlan) -> Array[Dictionary]:
	var ports: Array[Array] = []
	for place: RegionPlace in plan.places:
		ports.append(ports_of(place))
	var reach: float = plan.def.roofways.get("reach_m", REACH)
	var result: Array[Dictionary] = []
	for a: int in plan.places.size():
		for b: int in plan.places.size():
			if a == b or ports[a].is_empty() or ports[b].is_empty():
				continue
			for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var off: Vector2i = plan.places[b].area().position - plan.places[a].area().end
				var gap: int = off.x if side.x != 0 else off.y
				if gap < LEAST_GAP or gap > reach:
					continue
				var best: Dictionary = _closest(ports[a], ports[b], side)
				if best.is_empty():
					continue
				var stretches: Array[Rect2i] = _stretches(
					best["from"] as Array, best["to"] as Array, side
				)
				if _length(stretches) <= reach and _is_clear(plan, stretches, a, b):
					best.merge({"a": a, "b": b, "side": side})
					result.append(best)
	return result


static func _length(stretches: Array[Rect2i]) -> int:
	var length: int = 0
	for stretch: Rect2i in stretches:
		length += maxi(stretch.size.x, stretch.size.y) - WIDTH - 2
	return length


static func _is_clear(plan: RegionPlan, stretches: Array[Rect2i], a: int, b: int) -> bool:
	for index: int in plan.places.size():
		if index != a and index != b:
			for stretch: Rect2i in stretches:
				if stretch.intersects(plan.places[index].area()):
					return false
	return true


## The straight pieces of a catwalk with its railings, as rectangles.
static func _stretches(from: Array, to: Array, side: Vector2i) -> Array[Rect2i]:
	var corners: Array[Vector2i] = _corners(from, to, side)
	var result: Array[Rect2i] = []
	for index: int in corners.size() - 1:
		var low: Vector2i = corners[index].min(corners[index + 1])
		var high: Vector2i = corners[index].max(corners[index + 1])
		result.append(Rect2i(low, high - low + Vector2i.ONE * WIDTH).grow(1))
	return result


static func _faces(a: Rect2i, b: Rect2i, side: Vector2i) -> bool:
	if side == Vector2i.RIGHT:
		return a.end.x == b.position.x and a.position.y < b.end.y and b.position.y < a.end.y
	return a.end.y == b.position.y and a.position.x < b.end.x and b.position.x < a.end.x


static func _closest(from: Array, to: Array, side: Vector2i) -> Dictionary:
	var best: Dictionary = {}
	var best_offset: int = 0
	for near: Dictionary in from:
		for far: Dictionary in to:
			if near["side"] != side or far["side"] != -side:
				continue
			var step: Vector2i = (far["cells"][0] as Vector2i) - (near["cells"][0] as Vector2i)
			var offset: int = absi(step.y if side.x != 0 else step.x)
			if best.is_empty() or offset < best_offset:
				best = {"from": near["cells"], "to": far["cells"]}
				best_offset = offset
	return best


## Enough of them to join everything, and some more for luck.
func _choose(pairs: Array[Dictionary]) -> Array[Dictionary]:
	for index: int in range(pairs.size() - 1, 0, -1):
		var other: int = _random.randi_range(0, index)
		var held: Dictionary = pairs[index]
		pairs[index] = pairs[other]
		pairs[other] = held
	var groups: PackedInt32Array = _alone(_plan.places.size())
	var result: Array[Dictionary] = []
	for pair: Dictionary in pairs:
		var is_needed: bool = _join(groups, pair["a"] as int, pair["b"] as int)
		if _random.randf() < (_rules["spare_share"] as float) or is_needed:
			result.append(pair)
	return result


static func _alone(count: int) -> PackedInt32Array:
	var groups: PackedInt32Array = []
	for index: int in count:
		groups.append(index)
	return groups


## False when the two were joined already.
static func _join(groups: PackedInt32Array, a: int, b: int) -> bool:
	var from: int = groups[b]
	var to: int = groups[a]
	if from == to:
		return false
	for index: int in groups.size():
		if groups[index] == from:
			groups[index] = to
	return true


# --- What joins them


func _build(pair: Dictionary) -> void:
	var from: Array = pair["from"]
	var to: Array = pair["to"]
	var luck: float = _random.randf()
	var cables_share: float = _rules["cables_share"] as float
	var kind: Kind = Kind.CATWALK
	if luck < cables_share:
		kind = Kind.CABLES
		cables.append({"from": from[0], "to": to[-1]})
		cables.append({"from": to[0], "to": from[-1]})
	else:
		var route: Array[Vector2i] = _route(from, to, pair["side"] as Vector2i)
		var hole: Array[Vector2i] = []
		if luck < cables_share + (_rules["broken_share"] as float):
			hole = _hole(route)
		if not hole.is_empty():
			kind = Kind.BROKEN
		_lay(route, hole)
		for cell: Vector2i in from + to:
			landings[cell] = true
	links.append({"a": pair["a"], "b": pair["b"], "kind": kind})


## Where a catwalk starts, turns twice and ends: out to the middle of the road, along it, and on.
static func _corners(from: Array, to: Array, side: Vector2i) -> Array[Vector2i]:
	var start: Vector2i = (from[0] as Vector2i) + side
	var end: Vector2i = (to[0] as Vector2i) - side
	var across: Vector2i = Vector2i(side.y, side.x)
	var middle: Vector2i = start + Vector2i(Vector2((end - start) * side) / 2.0)
	var turn: Vector2i = middle * side + end * across
	return [start, middle, turn, end]


## The same, step by step.
func _route(from: Array, to: Array, side: Vector2i) -> Array[Vector2i]:
	var corners: Array[Vector2i] = _corners(from, to, side)
	var route: Array[Vector2i] = [corners[0]]
	for goal: Vector2i in corners.slice(1):
		while route[-1] != goal:
			route.append(route[-1] + (goal - route[-1]).sign())
	return route


func _lay(route: Array[Vector2i], hole: Array[Vector2i]) -> void:
	for corner: Vector2i in route:
		if corner not in hole:
			for cell: Vector2i in _square(corner):
				walk[cell] = true
	for corner: Vector2i in hole:
		for cell: Vector2i in _square(corner):
			gaps[cell] = true


## The part of a square of the catwalk that is outside the places it leads to.
func _square(corner: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y: int in WIDTH:
		for x: int in WIDTH:
			var cell: Vector2i = corner + Vector2i(x, y)
			if not _is_in_place(cell):
				result.append(cell)
	return result


## The steps to leave out in the middle of the longest straight piece, or none if it is short.
func _hole(route: Array[Vector2i]) -> Array[Vector2i]:
	var best: Vector2i = Vector2i.ZERO
	var from: int = 0
	for at: int in range(1, route.size()):
		var is_last: bool = at == route.size() - 1
		if is_last or route[at + 1] - route[at] != route[at] - route[at - 1]:
			if at - from > best.y - best.x:
				best = Vector2i(from, at)
			from = at
	# Each square covers one more cell than its step.
	var steps: int = (_rules["broken_cells"] as int) + 1
	var spare: int = best.y - best.x + 1 - steps - FIRM * 2
	var result: Array[Vector2i] = []
	if spare >= 0:
		var first: int = best.x + FIRM + _random.randi_range(0, spare)
		result.assign(route.slice(first, first + steps))
	return result


## Nobody walks off a catwalk, or out of a port that nothing leads to.
func _close_edges() -> void:
	var edges: Array[Vector2i] = walk.keys()
	for place: RegionPlace in _plan.places:
		for port: Dictionary in ports_of(place):
			edges.append_array(port["cells"] as Array[Vector2i])
	for cell: Vector2i in edges:
		for y: int in range(-1, 2):
			for x: int in range(-1, 2):
				var beside: Vector2i = cell + Vector2i(x, y)
				if not walk.has(beside) and not _is_in_place(beside):
					gaps[beside] = true
	for cell: Vector2i in walk:
		gaps.erase(cell)


func _is_in_place(cell: Vector2i) -> bool:
	return _plan.places.any(func(place: RegionPlace) -> bool: return place.area().has_point(cell))
