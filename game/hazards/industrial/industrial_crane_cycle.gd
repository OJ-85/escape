class_name IndustrialCraneCycle
extends RefCounted
## What a crane does with its load. It travels to and fro while it has power. When the load is
## released it falls after a warning, with or without power. Only power lifts it up again.

enum Phase { TRAVEL, WARNING, DOWN, HOIST }
enum News { NONE, LANDED, LIFTED }

var phase: Phase = Phase.TRAVEL
## Where on its track it is, from 0 to 1.
var place: float = 0.0
## Seconds between drops nobody asked for, for a crane with a bad brake. Zero for never.
var drops_every: float = 0.0

var _track_m: float = 1.0
var _way: float = 1.0
var _left: float = 0.0
var _until_drop: float = 0.0
var _tuning: TuningTable = Content.tuning(&"industrial")


func _init(track_m: float, drops_every_s: float = 0.0) -> void:
	_track_m = maxf(track_m, 1.0)
	drops_every = drops_every_s
	_until_drop = drops_every_s


## Lets go of the load. Returns false when it is not hanging.
func release() -> bool:
	if phase != Phase.TRAVEL:
		return false
	phase = Phase.WARNING
	_left = _tuning.number("crane.warning_seconds")
	return true


func advance(delta: float, has_power: bool) -> News:
	match phase:
		Phase.TRAVEL:
			if has_power:
				_travel(delta)
		Phase.WARNING:
			_left -= delta
			if _left <= 0.0:
				phase = Phase.DOWN
				_left = _tuning.number("crane.down_seconds")
				return News.LANDED
		Phase.DOWN:
			if has_power:
				_left -= delta
			if _left <= 0.0:
				phase = Phase.HOIST
				_left = _tuning.number("crane.hoist_seconds")
				return News.LIFTED
		Phase.HOIST:
			if has_power:
				_left -= delta
			if _left <= 0.0:
				phase = Phase.TRAVEL
				_until_drop = drops_every
	return News.NONE


## How high the load hangs, from 0 on the ground to 1.
func height() -> float:
	match phase:
		Phase.WARNING:
			# It slips first and then falls faster and faster.
			var share: float = clampf(_left / _tuning.number("crane.warning_seconds"), 0.0, 1.0)
			return 1.0 - (1.0 - share) ** 3
		Phase.DOWN:
			return 0.0
		Phase.HOIST:
			return 1.0 - clampf(_left / _tuning.number("crane.hoist_seconds"), 0.0, 1.0)
	return 1.0


func _travel(delta: float) -> void:
	place += _way * delta * _tuning.number("crane.travel_mps") / _track_m
	if place >= 1.0 or place <= 0.0:
		place = clampf(place, 0.0, 1.0)
		_way = 1.0 if place <= 0.0 else -1.0
	if drops_every > 0.0:
		_until_drop -= delta
		if _until_drop <= 0.0:
			release()
