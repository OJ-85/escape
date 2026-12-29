class_name LockAttempt
extends RefCounted
## One lock being picked: a pointer sweeps along a track, and each pin sets when it is stopped
## inside the pin's zone. Knows nothing about doors or input.

enum Result { SET, OPEN, SLIP, BROKE }

## Pins that are set already.
var pins_set: int = 0
## Slips since the last lockpick broke.
var slips: int = 0
var pins: int = 1

var _phase: float = 0.0
## The middle of each pin's zone.
var _centres: Array[float] = []
var _tuning: TuningTable = Content.tuning(&"loot")


## The same lock always has its zones in the same places.
func _init(lock_id: StringName) -> void:
	pins = _tuning.integer("lock.pins")
	var random: RandomNumberGenerator = Rng.fixed(&"lock", lock_id)
	for pin: int in pins:
		var half: float = _width(pin) / 2.0
		_centres.append(random.randf_range(half, 1.0 - half))


func advance(delta: float) -> void:
	var faster: float = 1.0 + _tuning.number("lock.sweep_faster_per_pin") * pins_set
	_phase = fmod(_phase + delta * faster / _tuning.number("lock.sweep_seconds"), 2.0)


## Where the pointer is, from 0 to 1.
func pointer() -> float:
	return _phase if _phase <= 1.0 else 2.0 - _phase


## Start and end of the zone of the current pin, from 0 to 1.
func zone() -> Vector2:
	var pin: int = mini(pins_set, pins - 1)
	var half: float = _width(pin) / 2.0
	return Vector2(_centres[pin] - half, _centres[pin] + half)


func is_in_zone() -> bool:
	return pointer() >= zone().x and pointer() <= zone().y


func is_open() -> bool:
	return pins_set >= pins


## Stops the pointer here.
func try_pin() -> Result:
	if is_in_zone():
		return set_pin()
	slips += 1
	if slips >= _tuning.integer("lock.slips_per_pick"):
		slips = 0
		return Result.BROKE
	return Result.SLIP


func set_pin() -> Result:
	pins_set += 1
	return Result.OPEN if is_open() else Result.SET


func _width(pin: int) -> float:
	return _tuning.number("lock.zone") - _tuning.number("lock.zone_narrower_per_pin") * pin
