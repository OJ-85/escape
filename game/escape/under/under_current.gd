class_name UnderCurrent
extends RefCounted
## The failing current of the mine lamps. Each section of the gallery has its own, which starts
## to run down when the player first steps into it. Turning a relay by hand brings some of it
## back, and less every time.

## Seconds of light that a section starts with.
var full: float = 1.0
## Seconds that a relay gives, as a factor. Somebody good with machines gets more out of it.
var bonus: float = 1.0

var _left: Dictionary[StringName, float] = {}
var _turns: Dictionary[StringName, int] = {}


func _init(full_seconds: float = 1.0) -> void:
	full = maxf(full_seconds, 0.1)


func has_started(section: StringName) -> bool:
	return _left.has(section)


func start(section: StringName) -> void:
	if not has_started(section):
		_left[section] = full


## The share of the light that is left, from 0 to 1. A section nobody has entered is full.
func share(section: StringName) -> float:
	return clampf((_left.get(section, full) as float) / full, 0.0, 1.0)


func is_live(section: StringName) -> bool:
	return share(section) > 0.0


## Turns a relay. `shares` is what the first, second and every later turn gives back.
func turn(section: StringName, shares: Array[float]) -> void:
	start(section)
	var turns: int = _turns.get(section, 0)
	var gain: float = full * shares[mini(turns, shares.size() - 1)] * bonus
	_turns[section] = turns + 1
	_left[section] = minf(_left[section] + gain, full)


## Lets time pass. Returns the sections that went dark just now.
func advance(delta: float) -> Array[StringName]:
	var died: Array[StringName] = []
	for section: StringName in _left:
		if _left[section] > 0.0:
			_left[section] = maxf(_left[section] - delta, 0.0)
			if _left[section] <= 0.0:
				died.append(section)
	return died


func save_state() -> Dictionary:
	var sections: Dictionary = {}
	for section: StringName in _left:
		sections[String(section)] = [_left[section], _turns.get(section, 0)]
	return sections


func load_state(sections: Dictionary) -> void:
	_left.clear()
	_turns.clear()
	for section: String in sections:
		var values: Array = sections[section]
		_left[StringName(section)] = values[0] as float
		_turns[StringName(section)] = int(values[1] as float)
