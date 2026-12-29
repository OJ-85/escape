class_name PlayerStamina
extends RefCounted
## Spends and refills the player's stamina meter. Anyone may spend from the meter directly;
## the refill then waits, just as it does after a sprint.

## The meter treats tiny changes as none, so it can stop just short of zero.
const EMPTY: float = 0.01

## True from running empty until enough has come back. Stops sprinting in stutters.
var exhausted: bool = false

var _meter: MeterComponent = null
var _modifiers: PlayerModifiers = null
var _tuning: TuningTable = Content.tuning(&"player")
var _last: float = 0.0
var _delay: float = 0.0


func _init(meter: MeterComponent, modifiers: PlayerModifiers) -> void:
	_meter = meter
	_modifiers = modifiers
	_last = meter.value
	meter.changed.connect(_on_changed)


func step(delta: float) -> void:
	if _delay > 0.0:
		_delay -= delta
		return
	var rate: float = _tuning.number("stamina.regen_per_second")
	_meter.value += rate * PlayerModifiers.total(_modifiers.stamina_regen) * delta


## For costs that run over time. Takes what is left when there is too little.
func drain(amount: float) -> void:
	_meter.value -= amount * PlayerModifiers.total(_modifiers.stamina_cost)


## For single actions. Spends all of it or nothing.
func try_spend(amount: float) -> bool:
	return _meter.try_spend(amount * PlayerModifiers.total(_modifiers.stamina_cost))


func _on_changed(value: float, _maximum: float) -> void:
	if value < _last:
		_delay = _tuning.number("stamina.regen_delay_seconds")
	_last = value
	if value <= EMPTY:
		if not exhausted:
			Services.audio.play_ui(&"sfx.player.winded")
		exhausted = true
	elif value >= _tuning.number("stamina.recover_at"):
		exhausted = false
