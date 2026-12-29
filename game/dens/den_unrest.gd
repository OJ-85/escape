class_name DenUnrest
extends RefCounted
## How close the pack of a den is to waking, from 0 to 100. Every noise that is louder than
## careful steps adds to it, and silence lets it settle again.

const MAX: float = 100.0

var value: float = 0.0
## From the moment it is full until it has settled completely.
var is_awake: bool = false

var _tuning: TuningTable = Content.tuning(&"dens")


## Returns true when this noise is the one that wakes them.
func add_noise(radius_m: float) -> bool:
	var over: float = maxf(radius_m - _tuning.number("unrest.quiet_noise_m"), 0.0)
	return add(over * _tuning.number("unrest.per_metre"))


func add(amount: float) -> bool:
	value = clampf(value + amount, 0.0, MAX)
	if is_awake or value < MAX:
		return false
	is_awake = true
	return true


func settle(delta: float) -> void:
	var rate: String = "unrest.settle_awake_per_second" if is_awake else "unrest.settle_per_second"
	value = maxf(value - _tuning.number(rate) * delta, 0.0)
	if value <= 0.0:
		is_awake = false
