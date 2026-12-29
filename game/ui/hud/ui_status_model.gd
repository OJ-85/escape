class_name UiStatusModel
extends RefCounted
## Decides what the status tag shows: smooth values, the trail of lost health and whether the
## tag is needed at all. Shares run from 0 to 1.

const MODE_ALWAYS: StringName = &"always"
const MODE_NEVER: StringName = &"never"

var health: float = 1.0
var stamina: float = 1.0
var viral_load: float = 0.0
## Follows health down after a moment, so the player sees how much a hit took.
var trail: float = 1.0
var opacity: float = 0.0

## Fades from 1 to 0 after an attack was refused for lack of stamina.
var refusal: float = 0.0

var _trail_wait: float = 0.0
var _awake: float = 0.0
var _tuning: TuningTable = Content.tuning(&"ui")


## Takes over the values of a new character without treating them as news.
func start(new_health: float, new_stamina: float, new_viral_load: float) -> void:
	health = new_health
	trail = new_health
	stamina = new_stamina
	viral_load = new_viral_load
	_awake = 0.0


func update(new_health: float, new_stamina: float, new_viral_load: float) -> void:
	if new_health < health:
		_trail_wait = _tuning.number("status_tag.loss_delay_seconds")
	var news: bool = (
		not is_equal_approx(new_health, health)
		or not is_equal_approx(new_stamina, stamina)
		or roundi(new_viral_load * 100.0) != roundi(viral_load * 100.0)
	)
	health = new_health
	stamina = new_stamina
	viral_load = new_viral_load
	if news:
		_awake = _tuning.number("status_tag.linger_seconds")


## An attack was swallowed. The bar says why.
func refuse() -> void:
	refusal = 1.0
	_awake = _tuning.number("status_tag.linger_seconds")


func advance(delta: float, mode: StringName) -> void:
	refusal = maxf(refusal - delta / _tuning.number("status_tag.refusal_seconds"), 0.0)
	_awake = maxf(_awake - delta, 0.0)
	_trail_wait = maxf(_trail_wait - delta, 0.0)
	if trail < health:
		trail = health
	elif _trail_wait <= 0.0:
		trail = move_toward(trail, health, _tuning.number("status_tag.loss_per_second") * delta)
	var target: float = 1.0 if is_wanted(mode) else 0.0
	opacity = move_toward(opacity, target, _tuning.number("status_tag.fade_per_second") * delta)


func is_wanted(mode: StringName) -> bool:
	if mode == MODE_ALWAYS or mode == MODE_NEVER:
		return mode == MODE_ALWAYS
	return _awake > 0.0 or is_health_critical() or is_stamina_critical() or is_viral_load_critical()


func is_health_critical() -> bool:
	return health <= _tuning.number("status_tag.critical_health")


func is_stamina_critical() -> bool:
	return stamina <= _tuning.number("status_tag.critical_stamina")


func is_viral_load_critical() -> bool:
	return viral_load >= _tuning.number("status_tag.critical_viral_load")
