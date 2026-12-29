class_name CauterizeClock
extends RefCounted
## When the state is burned: the day, what the player knows of it, and how far it was pushed
## back. It only does the sums. EscapeSystem watches the time.

const LANDS: StringName = &"lands"
const DELAYED: StringName = &"delayed"
const STOPPED: StringName = &"stopped"

var is_known: bool = false
var is_stopped: bool = false

## Days won, by the story action that won them.
var _delays: Dictionary[StringName, int] = {}


## False once it is stopped, and in games without a deadline.
func is_running() -> bool:
	return not is_stopped and _tuning().number("cauterize.enabled") > 0.0


## What became of it, for endings.
func fate() -> StringName:
	if is_stopped:
		return STOPPED
	return DELAYED if delay_days() > 0 else LANDS


func delay_days() -> int:
	var sum: int = 0
	for days: int in _delays.values():
		sum += days
	return mini(sum, _tuning().integer("cauterize.delay_max_days"))


## Each story action counts once. Returns the days that were really won.
func delay(action: StringName, days: int) -> int:
	if is_stopped or _delays.has(action):
		return 0
	var before: int = delay_days()
	_delays[action] = maxi(days, 0)
	return delay_days() - before


func day() -> int:
	return _tuning().integer("cauterize.day") + delay_days()


func days_left() -> int:
	return day() - GameClock.day()


## In-game hours until it falls. Negative once it has.
func hours_left() -> float:
	var dawn: float = Content.tuning(&"clock").number("phase_start.dawn")
	var since_dawn: float = fposmod(_tuning().number("cauterize.hour") - dawn, 24.0)
	return (day() - 1) * 24.0 + since_dawn - GameClock.total_minutes() / 60.0


func is_due() -> bool:
	return is_running() and hours_left() <= 0.0


func save_state() -> Dictionary:
	var delays: Dictionary = {}
	for action: StringName in _delays:
		delays[String(action)] = _delays[action]
	return {"known": is_known, "stopped": is_stopped, "delays": delays}


func load_state(state: Dictionary) -> void:
	is_known = state["known"] as bool
	is_stopped = state["stopped"] as bool
	_delays.clear()
	var delays: Dictionary = state["delays"]
	for action: String in delays:
		_delays[StringName(action)] = int(delays[action] as float)


static func _tuning() -> TuningTable:
	return Content.tuning(&"escape")
