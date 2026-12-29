class_name AirDefence
extends RefCounted
## The rules of the night at Tanner Field, without any nodes: how the work on the helicopter
## goes on, when the generator trips, what comes out of the dark, and when it is over.

signal power_failed
signal half_done
## The engine turns over, and everything in the valley hears it.
signal spooling
signal wave_due(enemies: Array[StringName])
signal ready_to_fly
signal lost

enum Phase { WORK, SPOOL, READY, LOST }

var phase: Phase = Phase.WORK
var hull: float = 0.0
## Seconds of light the pilot has had, and with them how far the engine has warmed up.
var worked: float = 0.0
var spooled: float = 0.0
var has_power: bool = true
var waves_sent: int = 0

## Shares of the work at which the generator trips. Those that are over are taken out.
var _faults: Array[float] = []
var _until_wave: float = 0.0
var _random: RandomNumberGenerator = null
var _strength: float = 1.0
var _tuning: TuningTable = Content.tuning(&"air")


func _init(random: RandomNumberGenerator, mode: StringName) -> void:
	_random = random
	_strength = _tuning.table("defence.modes").get(String(mode), 1.0) as float
	hull = hull_max()
	_until_wave = _tuning.number("defence.wave.first_s")
	var spread: float = _tuning.number("defence.faults.spread")
	for share: float in _tuning.numbers("defence.faults.at"):
		_faults.append(share + _random.randf_range(-spread, spread))


func hull_max() -> float:
	return _tuning.number("defence.hull")


func hull_share() -> float:
	return hull / hull_max()


func work_share() -> float:
	return clampf(worked / _tuning.number("defence.work_seconds"), 0.0, 1.0)


func spool_share() -> float:
	return clampf(spooled / _tuning.number("defence.spool_seconds"), 0.0, 1.0)


func is_over() -> bool:
	return phase == Phase.READY or phase == Phase.LOST


## `helped` is whether somebody who knows engines is there. The pilot stops while the player is
## away, but what is in the dark does not.
func advance(delta: float, is_player_near: bool, helped: bool) -> void:
	if is_over():
		return
	_count_waves(delta)
	if phase == Phase.SPOOL:
		spooled += delta
		if spooled >= _tuning.number("defence.spool_seconds"):
			phase = Phase.READY
			ready_to_fly.emit()
	elif has_power and is_player_near:
		_work(delta * (_tuning.number("defence.skilled_help") if helped else 1.0))


func restart_power() -> void:
	has_power = true


func damage(amount: float) -> void:
	if is_over() or amount <= 0.0:
		return
	hull = maxf(hull - amount, 0.0)
	if hull <= 0.0:
		phase = Phase.LOST
		lost.emit()


func can_patch() -> bool:
	return not is_over() and hull < hull_max()


func patch() -> void:
	if can_patch():
		hull = minf(hull + _tuning.number("defence.patch.health"), hull_max())


## What a wave is made of. Dear enemies first come later in the night.
func make_wave(index: int, budget: float) -> Array[StringName]:
	var result: Array[StringName] = []
	var left: float = budget
	while true:
		var kinds: Array[Dictionary] = []
		var total: float = 0.0
		for kind: Dictionary in _tuning.table("defence")["kinds"]:
			if (kind["from_wave"] as float) <= index and (kind["cost"] as float) <= left:
				kinds.append(kind)
				total += kind["weight"] as float
		if kinds.is_empty():
			return result
		var pick: float = _random.randf() * total
		for kind: Dictionary in kinds:
			pick -= kind["weight"] as float
			if pick <= 0.0 or kind == kinds.back():
				result.append(StringName(kind["enemy"] as String))
				left -= kind["cost"] as float
				break
	return result


func budget_of(index: int) -> float:
	var first: float = _tuning.number("defence.wave.budget")
	return (first + index * _tuning.number("defence.wave.growth")) * _strength


func save_state() -> Dictionary:
	return {
		"phase": phase,
		"hull": hull,
		"worked": worked,
		"spooled": spooled,
		"power": has_power,
		"waves": waves_sent,
		"faults": _faults.duplicate(),
		"until_wave": _until_wave,
	}


func load_state(state: Dictionary) -> void:
	phase = int(state["phase"] as float) as Phase
	hull = state["hull"] as float
	worked = state["worked"] as float
	spooled = state["spooled"] as float
	has_power = state["power"] as bool
	waves_sent = int(state["waves"] as float)
	_faults.assign(state["faults"] as Array)
	_until_wave = state["until_wave"] as float


func _work(seconds: float) -> void:
	var before: float = work_share()
	worked += seconds
	var now: float = work_share()
	if before < 0.5 and now >= 0.5:
		half_done.emit()
	if now >= 1.0:
		phase = Phase.SPOOL
		spooling.emit()
		wave_due.emit(make_wave(waves_sent, _tuning.number("defence.wave.last_budget") * _strength))
		waves_sent += 1
	elif not _faults.is_empty() and now >= _faults[0]:
		_faults.pop_front()
		has_power = false
		power_failed.emit()


func _count_waves(delta: float) -> void:
	_until_wave -= delta
	if _until_wave > 0.0 or phase != Phase.WORK:
		return
	_until_wave = _tuning.number("defence.wave.every_s")
	wave_due.emit(make_wave(waves_sent, budget_of(waves_sent)))
	waves_sent += 1
