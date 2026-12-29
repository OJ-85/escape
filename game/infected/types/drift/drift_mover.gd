class_name DriftMover
extends InfectedMover
## Follows the flow of the horde. Off on its own, it moves like any other infected.

var horde: DriftHorde = null
var is_flowing: bool = false:
	set(value):
		if value and not is_flowing:
			# The engine only avoids others for agents that have a target, whatever it is.
			_agent.target_position = _body.global_position
		is_flowing = value


func step(delta: float, speed_scale: float) -> void:
	if not is_flowing or not is_instance_valid(horde):
		super(delta, speed_scale)
		return
	moving = true
	_facing = Vector2.INF
	_speed_mps = horde.speed_of(_body)
	if _body.detail == InfectedSystem.Detail.MINIMAL and _push_left <= 0.0:
		# Too rarely called for the engine to keep it out of walls, but the field does.
		_body.velocity = horde.flow_at(_body) * Units.m(_speed_mps) * speed_scale
		_body.global_position += _body.velocity * delta
		_turn(delta)
		return
	super(delta, speed_scale)


func _direction() -> Vector2:
	if is_flowing and is_instance_valid(horde):
		return horde.flow_at(_body)
	return super()
