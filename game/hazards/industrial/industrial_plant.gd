class_name IndustrialPlant
extends RefCounted
## The valves and the wiring of one location. Only rules, no nodes, so a crane or a leak in a part
## of the map that is not loaded still has the right answer when it comes back.

enum Throw { OFF, ON, TRIPPED }

## How many circuits it can feed at once.
var capacity: int = 1

var _valves: Dictionary[StringName, bool] = {}
var _circuits: Dictionary[StringName, bool] = {}


func _init(most_circuits: int) -> void:
	capacity = most_circuits


## Says how a valve stands before anybody has touched it.
func declare_valve(line: StringName, starts_open: bool) -> void:
	if not _valves.has(line):
		_valves[line] = starts_open


func declare_circuit(circuit: StringName, is_on: bool) -> void:
	if not _circuits.has(circuit):
		_circuits[circuit] = is_on


func is_open(line: StringName) -> bool:
	return _valves.get(line, false)


## Opens a closed valve and closes an open one. Returns whether it is open now.
func turn(line: StringName) -> bool:
	_valves[line] = not is_open(line)
	return _valves[line]


func is_live(circuit: StringName) -> bool:
	return _circuits.get(circuit, false)


func live_count() -> int:
	return _circuits.values().count(true)


func circuits() -> Array[StringName]:
	return _circuits.keys()


## One circuit too many, and everything goes dark. So power is moved, not added.
func throw(circuit: StringName) -> Throw:
	if is_live(circuit):
		_circuits[circuit] = false
		return Throw.OFF
	if live_count() >= capacity:
		for each: StringName in _circuits:
			_circuits[each] = false
		return Throw.TRIPPED
	_circuits[circuit] = true
	return Throw.ON


func save_state() -> Dictionary:
	return {"valves": _as_text(_valves), "circuits": _as_text(_circuits)}


func load_state(data: Dictionary) -> void:
	_valves = _as_names(data["valves"] as Dictionary)
	_circuits = _as_names(data["circuits"] as Dictionary)


static func _as_text(states: Dictionary[StringName, bool]) -> Dictionary:
	var result: Dictionary = {}
	for id: StringName in states:
		result[String(id)] = states[id]
	return result


static func _as_names(data: Dictionary) -> Dictionary[StringName, bool]:
	var result: Dictionary[StringName, bool] = {}
	for id: String in data:
		result[StringName(id)] = data[id] as bool
	return result
