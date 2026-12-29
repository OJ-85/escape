class_name HideoutPower
extends RefCounted
## The generator of one hideout: its tank, and the loads it feeds. Pure arithmetic over
## in-game minutes, so it also runs while the player is away or asleep.

## Power came on or went off.
signal changed(powered: bool)

## Litres that count as empty, against rounding.
const DRY: float = 0.0001

var fuel_l: float = 0.0
var is_on: bool = false
## In-game minutes until a power cut ends.
var cut_minutes: float = 0.0
## Watts by load ID. A load stays connected while its chunk is unloaded.
var loads: Dictionary[StringName, float] = {}

var _was_powered: bool = false
var _tuning: TuningTable = Content.tuning(&"hideout")


func is_powered() -> bool:
	return is_on and fuel_l > DRY and cut_minutes <= 0.0


## Whether this load gets power now.
func feeds(load_id: StringName) -> bool:
	return is_powered() and loads.has(load_id)


func load_w() -> float:
	var total: float = 0.0
	for watts: float in loads.values():
		total += watts
	return total


func capacity_w() -> float:
	return _tuning.number("generator.capacity_w")


func tank_l() -> float:
	return _tuning.number("generator.tank_l")


## Returns false, and changes nothing, when the generator cannot carry it.
func connect_load(load_id: StringName, watts: float) -> bool:
	var others: float = load_w() - (loads.get(load_id, 0.0) as float)
	if others + watts > capacity_w():
		return false
	loads[load_id] = watts
	return true


## Whether something that draws power only for a moment could go off now.
func can_pulse(watts: float) -> bool:
	return is_powered() and load_w() + watts <= capacity_w()


## Burns the fuel for a load of some in-game minutes.
func pulse(watts: float, minutes: float) -> void:
	var litres: float = watts / 1000.0 * _tuning.number("generator.l_per_kwh") * minutes / 60.0
	fuel_l = maxf(fuel_l - litres, 0.0)
	_report()


func disconnect_load(load_id: StringName) -> void:
	loads.erase(load_id)


## Fuel use with the loads as they are now.
func litres_per_hour() -> float:
	return (
		_tuning.number("generator.idle_l_per_hour")
		+ load_w() / 1000.0 * _tuning.number("generator.l_per_kwh")
	)


## In-game hours until the tank is empty.
func hours_left() -> float:
	return fuel_l / litres_per_hour()


## Returns the litres that did not fit.
func add_fuel(litres: float) -> float:
	var added: float = minf(litres, tank_l() - fuel_l)
	fuel_l += added
	_report()
	return litres - added


func switch(on: bool) -> void:
	is_on = on and fuel_l > DRY
	_report()


## Stops the power for a while without switching the generator off.
func cut(minutes: float) -> void:
	cut_minutes = maxf(cut_minutes, minutes)
	_report()


func advance(minutes: float) -> void:
	var cut_part: float = minf(cut_minutes, minutes)
	cut_minutes -= cut_part
	if is_on:
		fuel_l = maxf(fuel_l - litres_per_hour() * (minutes - cut_part) / 60.0, 0.0)
		if fuel_l <= DRY:
			fuel_l = 0.0
			is_on = false
	_report()


func save_state() -> Dictionary:
	var saved_loads: Dictionary = {}
	for id: StringName in loads:
		saved_loads[String(id)] = loads[id]
	return {"fuel": fuel_l, "on": is_on, "cut": cut_minutes, "loads": saved_loads}


func load_state(state: Dictionary) -> void:
	fuel_l = state["fuel"] as float
	is_on = state["on"] as bool
	cut_minutes = state["cut"] as float
	loads.clear()
	var saved_loads: Dictionary = state["loads"]
	for id: String in saved_loads:
		loads[StringName(id)] = saved_loads[id] as float
	_report()


func _report() -> void:
	if is_powered() != _was_powered:
		_was_powered = is_powered()
		changed.emit(_was_powered)
