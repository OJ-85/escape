class_name HumanSentry
extends HumanMachine
## A machine that stands in one place and turns to and fro: a turret or a searchlight. When it
## is certain it follows its target, slowly enough that somebody quick gets around it.

var gun: HumanGun = null
## The middle of its sweep.
var ahead: float = 0.0

var _way: float = 1.0
var _is_placed: bool = false


func apply_def() -> void:
	super()
	gun = HumanGun.new($WeaponShooter as WeaponShooter, traits) if traits.has_gun() else null


## It cannot turn without having been placed, so the first frame tells where ahead is.
func advance(delta: float) -> void:
	if not _is_placed:
		_is_placed = true
		ahead = global_rotation
	super(delta)


func save_state() -> Dictionary:
	var data: Dictionary = super()
	data["ahead"] = snappedf(ahead if _is_placed else global_rotation, 0.0001)
	return data


func load_state(data: Dictionary) -> void:
	super(data)
	ahead = data["ahead"] as float
	_is_placed = true


func _work(delta: float) -> void:
	var is_tracking: bool = alert != Alert.CALM
	if is_tracking:
		var towards: float = global_position.angle_to_point(senses.last_known)
		_turn(towards, def.turn_speed_dps * (1.0 if alert == Alert.CERTAIN else 0.4), delta)
	else:
		var end: float = ahead + deg_to_rad(traits.sweep_degrees) / 2.0 * _way
		_turn(end, traits.sweep_dps, delta)
		if is_equal_approx(angle_difference(global_rotation, end), 0.0):
			_way = -_way
	if gun == null:
		return
	var target: Node2D = senses.valid_target()
	var on_target: bool = alert == Alert.CERTAIN and senses.sees_target and target != null
	if on_target:
		var off: float = angle_difference(
			global_rotation, global_position.angle_to_point(target.global_position)
		)
		on_target = absf(off) < deg_to_rad(5.0)
	var ahead_at: Vector2 = global_position + Vector2.from_angle(global_rotation) * 100.0
	gun.advance(delta, on_target, ahead_at)
	look.aim_at(clear_distance(global_rotation, gun.def.range_m), gun.steadiness)


func _turn(towards: float, degrees_per_second: float, delta: float) -> void:
	global_rotation = rotate_toward(
		global_rotation, towards, deg_to_rad(degrees_per_second) * delta
	)
