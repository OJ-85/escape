class_name DenPower
extends RefCounted
## The old wiring of a den. A breaker feeds the lamps of its circuit for a short while, then
## trips and has to cool down. In a cleared den nothing trips any more.

var is_steady: bool = false

var _is_cut: bool = false
## Seconds of light left, by circuit.
var _live: Dictionary[StringName, float] = {}
## Seconds until a breaker can be thrown again.
var _resting: Dictionary[StringName, float] = {}
var _tuning: TuningTable = Content.tuning(&"dens")


func is_live(circuit: StringName) -> bool:
	return _live.has(circuit)


func is_ready(circuit: StringName) -> bool:
	return not _is_cut and not _live.has(circuit) and not _resting.has(circuit)


## Returns false while it is lit or still too hot.
func throw(circuit: StringName) -> bool:
	if not is_ready(circuit):
		return false
	_live[circuit] = _tuning.number("breaker.lit_seconds")
	DenEvents.bus().circuit_changed.emit(circuit, true)
	return true


## Cuts the light at once, such as when something tears at the box.
func trip(circuit: StringName) -> void:
	if _live.erase(circuit):
		_resting[circuit] = _tuning.number("breaker.rest_seconds")
		DenEvents.bus().circuit_changed.emit(circuit, false)


## Every circuit, also those whose breaker is not loaded. Lasts until the den is entered anew.
func cut_off() -> void:
	_is_cut = true
	for circuit: StringName in _live.keys():
		trip(circuit)


func advance(delta: float) -> void:
	for circuit: StringName in _resting.keys():
		_resting[circuit] -= delta
		if _resting[circuit] <= 0.0:
			_resting.erase(circuit)
	if is_steady:
		return
	for circuit: StringName in _live.keys():
		_live[circuit] -= delta
		if _live[circuit] <= 0.0:
			trip(circuit)
