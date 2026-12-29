class_name TraversalFlow
extends RefCounted
## Flow: moves chained without stopping add up to three tiers. Standing still, or waiting too
## long for the next move, ends the chain. Every number is in the `flow` tuning table.

signal tier_changed(tier: int)

var points: float = 0.0
var tier: int = 0

var _left: float = 0.0
var _still: float = 0.0
var _last: StringName = &""
var _tuning: TuningTable = Content.tuning(&"traversal")


## Counts a finished move. Returns the Agility experience it is worth.
func add(move: StringName) -> float:
	var worth: float = _tuning.number("flow.points.%s" % move)
	# Hopping to and fro over one fence is not a run.
	if move == _last:
		worth *= _tuning.number("flow.repeat_share")
	_last = move
	points += worth
	_left = _tuning.number("flow.window_seconds")
	_still = 0.0
	_update_tier()
	var bonus: float = _tuning.number("flow.experience_bonus_per_tier") * tier
	return worth * _tuning.number("flow.experience_per_point") * (1.0 + bonus)


## Time between moves. Do not call it while a move is under way.
func step(delta: float, speed_mps: float) -> void:
	if points <= 0.0:
		return
	_left -= delta
	_still = _still + delta if speed_mps < _tuning.number("flow.stop_speed_mps") else 0.0
	if _left <= 0.0 or _still >= _tuning.number("flow.stop_seconds"):
		reset()


func reset() -> void:
	points = 0.0
	_left = 0.0
	_still = 0.0
	_last = &""
	_update_tier()


## Share of the time for the next move that is left.
func time_left() -> float:
	return clampf(_left / _tuning.number("flow.window_seconds"), 0.0, 1.0)


## Factor on every stamina cost.
func stamina_factor() -> float:
	return 1.0 - _tuning.number("flow.stamina_cut_per_tier") * tier


func _update_tier() -> void:
	var reached: int = 0
	for needed: float in _tuning.numbers("flow.tiers"):
		if points >= needed:
			reached += 1
	if reached != tier:
		tier = reached
		tier_changed.emit(tier)
