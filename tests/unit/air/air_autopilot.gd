extends RefCounted
## Flies like somebody who watches the screen: looks a little ahead, keeps out of light, masts and
## rings, and burns a flare when drones have found it.

const AHEAD: Array[float] = [0.4, 0.8, 1.3, 1.9]
const FLARE_REST: float = 5.0
const DECIDE_EVERY: float = 0.15

var _steer: Vector2 = Vector2.ZERO
var _next: float = 0.0
var _last_flare: float = -FLARE_REST


func steer(flight: AirFlight) -> Vector2:
	if flight.seconds < _next:
		return _steer
	_next = flight.seconds + DECIDE_EVERY
	_maybe_flare(flight)
	var best: float = INF
	for forward: float in [1.0, 0.0, -1.0]:
		for side: float in [0.0, -1.0, 1.0, -0.5, 0.5]:
			var cost: float = _cost(flight, Vector2(forward, side))
			if cost < best:
				best = cost
				_steer = Vector2(forward, side)
	return _steer


func _maybe_flare(flight: AirFlight) -> void:
	if not flight.is_certain() or flight.seconds - _last_flare < FLARE_REST:
		return
	for drone: AirFlight.Drone in flight.drones:
		if drone.at.distance_to(flight.at) < 80.0:
			_last_flare = flight.seconds
			flight.burn_flare()
			return


func _cost(flight: AirFlight, way: Vector2) -> float:
	var speed: Vector2 = Vector2(30.0 + way.x * 11.0, way.y * 27.0)
	var course: AirFlightCourse = flight.course
	var cost: float = absf(way.y) * 0.4 - way.x
	for ahead: float in AHEAD:
		var at: Vector2 = flight.at + speed * ahead
		cost += maxf(absf(at.y) - course.half_width + 10.0, 0.0) * 0.5
		for mast: Vector2 in course.masts:
			cost += maxf(12.0 - mast.distance_to(at), 0.0) * 3.0
		for beam: AirFlightCourse.Beam in course.beams:
			cost += maxf(24.0 - beam.spot.distance_to(at), 0.0) * 0.6
		for shell: AirFlight.Mark in flight.shells:
			if absf(shell.life - ahead) < 0.5:
				cost += maxf(17.0 - shell.at.distance_to(at), 0.0) * 1.5
		if course.is_smoke(at):
			cost -= 6.0 if flight.exposure > 0.2 else 1.5
	return cost
