class_name RegionPopulation
extends RefCounted
## How many infected roam in each block of a region. Far from the player they are only these
## numbers: they drift from block to block, follow noise and slowly come back after losses.
## RegionCrowd turns the ones near the player into real characters.

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var types: Array[StringName] = []

var _blocks: Vector2i = Vector2i.ZERO
var _targets: PackedInt32Array = []
## For each type, one number per block.
var _counts: Array[PackedInt32Array] = []
## For each type, how many are characters at the moment.
var _away: PackedInt32Array = []
## How much each block draws them, without noise.
var _pull: PackedFloat32Array = []
var _lure: PackedFloat32Array = []
var _minutes: float = 0.0
var _random: RandomNumberGenerator = null
var _tuning: TuningTable = Content.tuning(&"worldgen")


func _init(plan: RegionPlan, random: RandomNumberGenerator) -> void:
	_random = random
	_blocks = plan.def.blocks
	_pull.resize(_blocks.x * _blocks.y)
	_pull.fill(1.0)
	_lure.resize(_pull.size())
	for place: RegionPlace in plan.places:
		if place.info().is_den:
			for index: int in _pull.size():
				if place.blocks.has_point(_block(index)):
					_pull[index] = plan.def.population.get("den_pull", 1.0)
	for entry: Dictionary in plan.def.population.get("types", []):
		types.append(StringName(entry["enemy"] as String))
		_targets.append(int(entry["count"] as float))
		var counts: PackedInt32Array = []
		counts.resize(_pull.size())
		_counts.append(counts)
	_draw_to_condition(plan)
	_away.resize(types.size())


## More of them are where something has happened to a part of the region.
func _draw_to_condition(plan: RegionPlan) -> void:
	var rules: Dictionary = plan.condition_rules()
	if rules.is_empty():
		return
	for index: int in _pull.size():
		var middle: Vector2i = plan.def.block_area(Rect2i(_block(index), Vector2i.ONE)).get_center()
		var off: Vector2 = Vector2(middle - (plan.condition["cell"] as Vector2i))
		if off.length() < (plan.condition["radius"] as float):
			_pull[index] *= rules.get("pull", 1.0) as float


## Fills an untouched region.
func populate() -> void:
	for type: int in types.size():
		_add(type, _targets[type])


func count(block: Vector2i, type: int) -> int:
	return _counts[type][_index(block)]


## Including those that are characters.
func total(type: int) -> int:
	var sum: int = _away[type]
	for number: int in _counts[type]:
		sum += number
	return sum


# --- Characters


## One of them becomes a character.
func take(block: Vector2i, type: int) -> void:
	_counts[type][_index(block)] -= 1
	_away[type] += 1


## A character is far away again.
func put_back(block: Vector2i, type: int) -> void:
	_counts[type][_index(block)] += 1
	_away[type] -= 1


## A character has died.
func lose(type: int) -> void:
	_away[type] -= 1


# --- Time


## A noise draws them towards its block for a while.
func hear(block: Vector2i, radius_m: float) -> void:
	_lure[_index(block)] += radius_m * _tuning.number("population.lure_per_metre")


func advance(minutes: float) -> void:
	_minutes += minutes
	var step: float = _tuning.number("population.step_minutes")
	while _minutes >= step:
		_minutes -= step
		_drift()


## New ones come from the dens and from outside. Called once a day.
func refill() -> void:
	for type: int in types.size():
		var missing: int = maxi(_targets[type] - total(type), 0)
		_add(type, ceili(missing * _tuning.number("population.refill_share")))


func _drift() -> void:
	var share: float = _tuning.number("population.move_share")
	for type: int in types.size():
		var now: PackedInt32Array = _counts[type]
		var next: PackedInt32Array = now.duplicate()
		for index: int in now.size():
			for _one: int in now[index]:
				if _random.randf() < share:
					next[index] -= 1
					next[_next_block(index)] += 1
		_counts[type] = next
	for index: int in _lure.size():
		_lure[index] *= _tuning.number("population.lure_kept")


## Prefers dens and noise, but a block with neither also gets its share.
func _next_block(index: int) -> int:
	var choices: PackedInt32Array = [index]
	var weights: PackedFloat32Array = [
		(_pull[index] + _lure[index]) * _tuning.number("population.stay_weight")
	]
	for side: Vector2i in SIDES:
		var block: Vector2i = _block(index) + side
		if Rect2i(Vector2i.ZERO, _blocks).has_point(block):
			choices.append(_index(block))
			weights.append(_pull[_index(block)] + _lure[_index(block)])
	return choices[_random.rand_weighted(weights)]


func _add(type: int, number: int) -> void:
	for _one: int in number:
		_counts[type][_random.rand_weighted(_pull)] += 1


func _index(block: Vector2i) -> int:
	return block.y * _blocks.x + block.x


func _block(index: int) -> Vector2i:
	return Vector2i(index % _blocks.x, floori(index / float(_blocks.x)))


# --- Saving


## Characters count as being away. RegionCrowd saves them.
func save_state() -> Dictionary:
	var counts: Dictionary = {}
	for type: int in types.size():
		counts[String(types[type])] = Array(_counts[type])
	return {"counts": counts, "lure": Array(_lure), "minutes": _minutes}


## False when it does not fit this region any more.
func load_state(state: Dictionary) -> bool:
	var lure: Array = state["lure"]
	if lure.size() != _lure.size():
		return false
	for index: int in lure.size():
		_lure[index] = lure[index] as float
	_minutes = state["minutes"] as float
	var counts: Dictionary = state["counts"]
	for type: int in types.size():
		var saved: Array = counts.get(String(types[type]), [])
		if saved.is_empty():
			_add(type, _targets[type])
		for index: int in saved.size():
			_counts[type][index] = int(saved[index] as float)
	return true


## A character that a save brings back. It is not in the numbers.
func add_away(type: int) -> void:
	_away[type] += 1
