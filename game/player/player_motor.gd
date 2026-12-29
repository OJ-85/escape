class_name PlayerMotor
extends RefCounted
## Turns what the player wants into a velocity: gaits, acceleration and the dodge.
## Knows nothing about input devices or physics, so its rules can be tested alone.

enum Gait { IDLE, WALK, JOG, SPRINT, DODGE }

const GAIT_NAMES: Array[StringName] = [&"idle", &"walk", &"jog", &"sprint", &"dodge"]

var gait: Gait = Gait.IDLE

var _stamina: PlayerStamina = null
var _modifiers: PlayerModifiers = null
var _tuning: TuningTable = Content.tuning(&"player")
var _dodge_velocity: Vector2 = Vector2.ZERO
var _dodge_left: float = 0.0
var _invulnerable_left: float = 0.0
var _cooldown_left: float = 0.0


func _init(stamina: PlayerStamina, modifiers: PlayerModifiers) -> void:
	_stamina = stamina
	_modifiers = modifiers


## The velocity for this physics frame. `move` is the stick, up to length 1. `careful` holds
## the player to a walk, which a keyboard cannot ask for by tilting.
func step(
	current: Vector2, move: Vector2, wants_sprint: bool, careful: bool, delta: float
) -> Vector2:
	# Half a frame of slack keeps rounding from adding a frame to the dodge.
	var slack: float = delta * 0.5
	_invulnerable_left = _count_down(_invulnerable_left, delta, slack)
	if _dodge_left > 0.0:
		_dodge_left = _count_down(_dodge_left, delta, slack)
		gait = Gait.DODGE
		return _dodge_velocity
	if gait == Gait.DODGE:
		# Leave the dodge at running pace instead of sliding out of it.
		current = current.limit_length(_speed("jog"))
	_cooldown_left = _count_down(_cooldown_left, delta, slack)
	gait = _pick_gait(move.length(), wants_sprint, careful)
	var target: Vector2 = move.normalized() * _target_speed(move.length())
	var braking: bool = target.length_squared() < current.length_squared()
	var rate: float = _tuning.number("braking_mps2" if braking else "acceleration_mps2")
	return current.move_toward(target, Units.m(rate) * delta)


## Starts a dodge. Refuses during another one, right after it, without the stamina, or when
## something holds the player to a standstill, such as a stagger.
func try_dodge(direction: Vector2) -> bool:
	if _dodge_left > 0.0 or _cooldown_left > 0.0 or direction == Vector2.ZERO:
		return false
	if _speed_factor() <= 0.0 or not _stamina.try_spend(_tuning.number("dodge.stamina")):
		return false
	_dodge_left = _tuning.number("dodge.seconds")
	_invulnerable_left = _tuning.number("dodge.invulnerable_seconds")
	_cooldown_left = _tuning.number("dodge.cooldown_seconds")
	var speed: float = Units.m(_tuning.number("dodge.distance_m")) / _dodge_left
	_dodge_velocity = direction.normalized() * speed
	return true


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func _pick_gait(tilt: float, wants_sprint: bool, careful: bool) -> Gait:
	if tilt <= 0.0 or _speed_factor() <= 0.0:
		return Gait.IDLE
	if careful or tilt <= _tuning.number("walk.stick_tilt"):
		return Gait.WALK
	return Gait.SPRINT if wants_sprint and not _stamina.exhausted else Gait.JOG


## Walking follows the stick from standstill, and jogging from walking to full pace.
func _target_speed(tilt: float) -> float:
	var walk: float = _speed("walk")
	var walk_tilt: float = _tuning.number("walk.stick_tilt")
	match gait:
		Gait.WALK:
			return walk * minf(tilt / walk_tilt, 1.0)
		Gait.JOG:
			return remap(minf(tilt, 1.0), walk_tilt, 1.0, walk, _speed("jog"))
		Gait.SPRINT:
			return _speed("sprint")
	return 0.0


func _speed(gait_name: String) -> float:
	return Units.m(_tuning.number("%s.speed_mps" % gait_name)) * _speed_factor()


func _speed_factor() -> float:
	return PlayerModifiers.total(_modifiers.speed)


func _count_down(left: float, delta: float, slack: float) -> float:
	left -= delta
	return left if left > slack else 0.0
