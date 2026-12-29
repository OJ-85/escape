class_name RiverAlarm
extends RefCounted
## How far the river has pricked up its ears. An engine at full ahead fills it, bumps add to it,
## and quiet lets it sink. Once full, the shore says over the radio where the boat is, and goes
## on until it has sunk again. So full ahead is for breaking away, not for travelling.
## Knows no world, so its rules can be tested alone.

signal raised

## From 0 (nobody listens) to 1 (everybody does).
var level: float = 0.0
## The patrol craft are being sent after the boat.
var is_raised: bool = false

## A table with `full_seconds`, `slow_calm_seconds`, `drift_calm_seconds`, `bump` and `over_at`.
var _numbers: Dictionary = {}


func _init(numbers: Dictionary) -> void:
	_numbers = numbers


## Time passes in this gear. `cover` below 1 is a night that drowns out part of the noise.
func step(gear: BoatMotor.Gear, cover: float, delta: float) -> void:
	match gear:
		BoatMotor.Gear.FULL:
			_change(delta * cover / _number("full_seconds"))
		BoatMotor.Gear.SLOW:
			_change(-delta / _number("slow_calm_seconds"))
		_:
			_change(-delta / _number("drift_calm_seconds"))


## Ran into something, which carries over the water.
func bump(cover: float) -> void:
	_change(_number("bump") * cover)


func _change(amount: float) -> void:
	level = clampf(level + amount, 0.0, 1.0)
	if level >= 1.0 and not is_raised:
		is_raised = true
		raised.emit()
	elif level <= _number("over_at"):
		is_raised = false


func _number(key: String) -> float:
	return _numbers[key] as float
