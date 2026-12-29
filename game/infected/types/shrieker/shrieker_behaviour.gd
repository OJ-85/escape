extends InfectedSkirmisher
## Screams as soon as it is sure of its prey, and every infected in earshot comes. The breath it
## draws first is the moment to stop it: a stagger or its death cuts the scream off.

const SHAKE: float = 0.35


func setup(infected: Infected) -> void:
	super(infected)
	ScreamMark.put_on(body)


func wants_special(target: Node2D) -> bool:
	return body.perception.sees_target and _distance_m(target) <= body.def.param("scream_reach_m")


func _special_begins() -> void:
	_timer = body.def.param("scream_seconds")
	NoiseEmitter.of(body).emit_noise(&"noise.infected.scream")
	Events.fx.shake_requested.emit(SHAKE, _timer * 0.5)


func _special_runs(_delta: float) -> bool:
	return _timer > 0.0
