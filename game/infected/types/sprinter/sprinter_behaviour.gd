extends InfectedBehaviour
## Outruns the player in bursts, then has to catch its breath. The rest is the moment to
## break away or strike.

## Counts up through one burst and the rest after it.
var _cycle: float = 0.0


func chase_speed() -> float:
	var resting: bool = _cycle > body.def.param("burst_seconds")
	return body.def.chase_speed_mps * (body.def.param("rest_speed") if resting else 1.0)


func act(delta: float) -> void:
	super(delta)
	if body.state == Infected.State.CHASE:
		var length: float = body.def.param("burst_seconds") + body.def.param("rest_seconds")
		_cycle = fmod(_cycle + delta, length)
	elif body.state != Infected.State.ATTACK:
		_cycle = 0.0
