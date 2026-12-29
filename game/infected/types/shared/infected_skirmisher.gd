class_name InfectedSkirmisher
extends InfectedTypeBehaviour
## Base of the types that fight from a distance. While the special rests it backs away from prey
## nearer than `keep_near_m` and otherwise stands and stares. Cornered, it strikes.

const FLIGHT_M: float = 3.0

var _is_fleeing: bool = false
var _refuge: Vector2 = Vector2.ZERO


## Whether it minds being near its prey now.
func keeps_distance() -> bool:
	return true


func _think_chase(delta: float) -> void:
	var sense: InfectedPerception = body.perception
	var target: Node2D = sense.valid_target()
	if target == null or _rest <= 0.0 or not sense.sees_target or not keeps_distance():
		_is_fleeing = false
		super(delta)
		return
	sense.look(delta)
	var distance: float = _distance_m(target)
	if distance > body.def.param("keep_far_m"):
		body.mover.go_to(sense.last_known, chase_speed())
	elif distance >= body.def.param("keep_near_m"):
		_is_fleeing = false
		body.mover.stop()
		body.mover.face(target.global_position)
	elif _is_cornered():
		body.mover.face(target.global_position)
		if can_attack(target):
			body.set_state(Infected.State.ATTACK)
	else:
		_is_fleeing = true
		var way: Vector2 = target.global_position.direction_to(body.global_position)
		_refuge = body.global_position + way * Units.m(FLIGHT_M)
		body.mover.go_to(_refuge, chase_speed())
		# Backwards, because it would lose sight of its prey if it turned.
		body.mover.face(target.global_position)


## It wanted to get away and has stopped short of the place.
func _is_cornered() -> bool:
	var is_short: bool = body.global_position.distance_to(_refuge) > Units.PER_METRE
	return _is_fleeing and not body.mover.moving and is_short
