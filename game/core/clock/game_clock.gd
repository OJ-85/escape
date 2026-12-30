extends Node
## Autoload `GameClock`: the only source of time of day. Runs while the game is being played.
## A day starts at dawn, so the night after day 3 still belongs to day 3.

const HOURS: int = 24
const MINUTES_PER_DAY: float = HOURS * 60.0
const DAWN: StringName = &"dawn"
const DAY: StringName = &"day"
const DUSK: StringName = &"dusk"
const NIGHT: StringName = &"night"

const PHASE_KEYS: Dictionary[StringName, String] = {
	DAWN: "phase_start.dawn",
	DAY: "phase_start.day",
	DUSK: "phase_start.dusk",
	NIGHT: "phase_start.night",
}

## Extra speed, for sleeping and debugging.
var time_scale: float = 1.0
## Cutscenes and tests can stop the clock.
var running: bool = true

## In-game minutes since dawn of day 1.
var _minutes: float = 0.0


func _ready() -> void:
	reset()


func _process(delta: float) -> void:
	if running and GameFlow.state == GameFlow.State.PLAYING:
		advance(delta * _tuning().number("minutes_per_second") * time_scale)


## Back to the start of a new game.
func reset() -> void:
	_minutes = _minutes_at(1, _tuning().number("start_hour"))
	time_scale = 1.0
	running = true


## In-game minutes since dawn of day 1. Use it to measure durations.
func total_minutes() -> float:
	return _minutes


func day() -> int:
	return floori(_minutes / MINUTES_PER_DAY) + 1


## Hour of the day from 0 to just under 24, such as 13.5 for half past one.
func hour() -> float:
	return fposmod(_minutes / 60.0 + _dawn_hour(), HOURS)


func phase() -> StringName:
	return _phase_at(hour())


func is_night() -> bool:
	return phase() == NIGHT


## Progress through the current phase from 0 to 1, for blending light and music.
func phase_progress() -> float:
	var start: float = _phase_start(phase())
	var length: float = fposmod(_phase_start(_phase_after(phase())) - start, HOURS)
	return fposmod(hour() - start, HOURS) / length


## Moves time forward and reports every hour, phase and day passed on the way, in order.
func advance(minutes: float) -> void:
	_pass_until(_minutes + maxf(minutes, 0.0))


func _pass_until(target: float) -> void:
	while true:
		# Phases start on whole hours, so stopping at each hour misses nothing.
		var next_hour: float = (floorf(_minutes / 60.0) + 1.0) * 60.0
		if next_hour > target:
			break
		var old_phase: StringName = phase()
		_minutes = next_hour
		Events.world.hour_passed.emit(day(), roundi(hour()) % HOURS)
		if phase() != old_phase:
			Events.world.phase_changed.emit(old_phase, phase())
		if is_equal_approx(hour(), _dawn_hour()):
			Events.world.day_started.emit(day())
	_minutes = target


## Moves forward to the next time the clock shows this hour.
func advance_to_hour(target_hour: float) -> void:
	var target: float = _minutes + fposmod(target_hour - hour(), HOURS) * 60.0
	# Rounding may leave the sum a hair short of the hour, which would then only pass in the
	# next frame, when the caller has long gone on as if it had.
	_pass_until(maxf(roundf(target * 1000.0) / 1000.0, _minutes))


## Jumps without reporting anything passed on the way. For loading, tests and debugging.
func set_time(new_day: int, new_hour: float) -> void:
	_minutes = _minutes_at(new_day, new_hour)


func save_state() -> Dictionary:
	return {"minutes": _minutes}


func load_state(state: Dictionary) -> void:
	_minutes = state["minutes"] as float


func _tuning() -> TuningTable:
	return Content.tuning(&"clock")


func _dawn_hour() -> float:
	return _phase_start(DAWN)


func _phase_start(phase_name: StringName) -> float:
	return _tuning().number(PHASE_KEYS[phase_name])


func _phase_after(phase_name: StringName) -> StringName:
	return {DAWN: DAY, DAY: DUSK, DUSK: NIGHT, NIGHT: DAWN}[phase_name]


func _phase_at(at_hour: float) -> StringName:
	if at_hour < _dawn_hour() or at_hour >= _phase_start(NIGHT):
		return NIGHT
	if at_hour < _phase_start(DAY):
		return DAWN
	return DAY if at_hour < _phase_start(DUSK) else DUSK


func _minutes_at(at_day: int, at_hour: float) -> float:
	return (at_day - 1) * MINUTES_PER_DAY + fposmod(at_hour - _dawn_hour(), HOURS) * 60.0
