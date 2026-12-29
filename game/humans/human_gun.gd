class_name HumanGun
extends RefCounted
## The gun of a human or a machine: aim, bursts and reloading. Rounds come from thin air, but
## the pauses to reload are real and are the moment to strike.

var def: WeaponDef = null
var rounds: int = 0
## From 0 to 1: how long it has held its aim. It fires at 1.
var steadiness: float = 0.0

var _shooter: WeaponShooter = null
var _traits: HumanTraits = null
var _wait: float = 0.0
var _left_in_burst: int = 0
var _reload: float = 0.0


func _init(shooter: WeaponShooter, traits: HumanTraits) -> void:
	_shooter = shooter
	_traits = traits
	def = traits.weapon_def()
	rounds = def.magazine
	_left_in_burst = traits.burst


func is_reloading() -> bool:
	return _reload > 0.0


## Reloads now if any round is missing, such as while in cover.
func reload() -> void:
	if not is_reloading() and rounds < def.magazine:
		_reload = def.reload_seconds
		steadiness = 0.0


## A stagger costs the aim and starts the reload anew.
func interrupt() -> void:
	steadiness = 0.0
	if is_reloading():
		_reload = def.reload_seconds


## Call once per physics frame. While `on_target`, it aims and then fires at the point.
## Returns true in the frame of a shot.
func advance(delta: float, on_target: bool, at: Vector2) -> bool:
	_wait -= delta
	if is_reloading():
		_reload -= delta
		if _reload <= 0.0:
			rounds = def.magazine
		return false
	if rounds <= 0:
		reload()
		return false
	var change: float = delta / maxf(_traits.aim_seconds, 0.01)
	steadiness = clampf(steadiness + (change if on_target else -change), 0.0, 1.0)
	if not on_target or steadiness < 1.0 or _wait > 0.0:
		return false
	var direction: Vector2 = _shooter.global_position.direction_to(at)
	_shooter.shoot(def, direction, _traits.spread_scale, null, at)
	rounds -= 1
	_left_in_burst -= 1
	_wait = def.fire_seconds
	if _left_in_burst <= 0:
		_left_in_burst = _traits.burst
		_wait = _traits.burst_rest_s
	return true
