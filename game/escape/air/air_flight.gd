class_name AirFlight
extends RefCounted
## The rules of the flight over the Line, without any picture. Everything is in metres and
## seconds. Being seen is what brings the drones, so light, smoke and flares decide it.

signal seen
signal lost_sight
signal drones_came
signal line_ahead
signal hit(at: Vector2)
signal shot_fired(at: Vector2)
signal flare_burnt(at: Vector2)
signal shell_burst(at: Vector2)
signal drone_down(at: Vector2)
signal crashed
signal escaped


class Drone:
	var at: Vector2 = Vector2.ZERO
	var velocity: Vector2 = Vector2.ZERO
	var side: float = 1.0
	var battery: float = 0.0
	var until_shot: float = 0.0
	var shots_left: int = 0
	var is_hunting: bool = false
	## Where it last saw something worth following.
	var last_seen: Vector2 = Vector2.ZERO


class Shot:
	var at: Vector2 = Vector2.ZERO
	var velocity: Vector2 = Vector2.ZERO
	var life: float = 0.0


## A flare that burns, or a shell on its way: a place and the seconds left.
class Mark:
	var at: Vector2 = Vector2.ZERO
	var life: float = 0.0


var course: AirFlightCourse = null
var at: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var hull: float = 0.0
var hull_max: float = 0.0
var flares_left: int = 0
## From 0, nobody knows, to 1.
var exposure: float = 0.0
var is_lit: bool = false
var is_hidden: bool = false
var seconds: float = 0.0
var is_over: bool = false
## The box of a drone still answers for the helicopter. Drones take it for one of theirs, and
## the guns of the Line know exactly where it is.
var has_transponder: bool = false
var drones: Array[Drone] = []
var shots: Array[Shot] = []
var flares: Array[Mark] = []
var shells: Array[Mark] = []

var _random: RandomNumberGenerator = null
## Factor on everything that hurts, from the difficulty.
var _harm: float = 1.0
var _waves_sent: int = 0
var _until_shell: float = 0.0
var _mast_grace: float = 0.0
var _was_seen: bool = false
var _knows_line: bool = false
var _tuning: TuningTable = Content.tuning(&"air")


func _init(
	over: AirFlightCourse, random: RandomNumberGenerator, harm: float = 1.0, is_helped: bool = false
) -> void:
	course = over
	_random = random
	_harm = harm
	hull_max = _number("craft.hull") + (_number("craft.skilled_help") if is_helped else 0.0)
	hull = hull_max
	flares_left = _tuning.integer("flight.craft.flares")
	velocity.x = _number("craft.cruise_mps")


## `steer` is forward and sideways, each from -1 to 1.
func advance(delta: float, steer: Vector2) -> void:
	if is_over:
		return
	seconds += delta
	_move(delta, steer)
	_look(delta)
	_send_drones()
	for drone: Drone in drones.duplicate():
		_fly_drone(drone, delta)
	_fly_shots(delta)
	_shell(delta)
	_age(flares, delta)
	_touch_masts(delta)
	if not is_over and at.x >= course.length:
		is_over = true
		escaped.emit()


func burn_flare() -> bool:
	if is_over or flares_left <= 0:
		return false
	flares_left -= 1
	var flare: Mark = Mark.new()
	flare.at = at
	flare.life = _number("flare.seconds")
	flares.append(flare)
	exposure = minf(exposure, _number("seen.certain") * 0.5)
	flare_burnt.emit(at)
	return true


func progress() -> float:
	return clampf(at.x / course.length, 0.0, 1.0)


func is_certain() -> bool:
	return exposure >= _number("seen.certain")


func is_past_line() -> bool:
	return at.x >= course.line


# --- The helicopter


func _move(delta: float, steer: Vector2) -> void:
	var cruise: float = _number("craft.cruise_mps")
	var end: float = _number("craft.fast_mps") if steer.x > 0.0 else _number("craft.slow_mps")
	var wanted: Vector2 = Vector2(
		lerpf(cruise, end, absf(clampf(steer.x, -1.0, 1.0))),
		clampf(steer.y, -1.0, 1.0) * _number("craft.side_mps")
	)
	velocity = velocity.move_toward(wanted, _number("craft.accel_mps2") * delta)
	at += velocity * delta
	if absf(at.y) > course.half_width:
		at.y = clampf(at.y, -course.half_width, course.half_width)
		velocity.y = 0.0


func _hurt(amount: float) -> void:
	if is_over:
		return
	hull = maxf(hull - amount * _harm, 0.0)
	hit.emit(at)
	if hull <= 0.0:
		is_over = true
		crashed.emit()


func _touch_masts(delta: float) -> void:
	_mast_grace -= delta
	var reach: float = _number("mast.radius_m")
	for mast: Vector2 in course.masts:
		for drone: Drone in drones.duplicate():
			if drone.at.distance_to(mast) < reach:
				drones.erase(drone)
				drone_down.emit(drone.at)
		if _mast_grace <= 0.0 and at.distance_to(mast) < reach + _number("craft.radius_m") * 0.6:
			_mast_grace = _number("mast.grace_s")
			_hurt(_number("mast.damage"))


# --- Being seen


func _look(delta: float) -> void:
	is_hidden = course.is_smoke(at)
	is_lit = false
	var radius: float = _number("course.light_radius_m")
	for beam: AirFlightCourse.Beam in course.beams:
		# Those far behind or ahead do not matter, and nobody sees them.
		if absf(beam.site.x - at.x) > 260.0:
			continue
		var is_near: bool = beam.spot.distance_to(at) < radius * 1.5
		var can_reach: bool = beam.site.distance_to(at) < beam.reach * 1.35
		beam.is_on_prey = is_near and can_reach and not is_hidden and exposure > 0.1
		var goal: Vector2 = at if beam.is_on_prey else beam.wanted(seconds)
		var pace: float = _number("seen.light_follow_mps") * (1.0 if beam.is_on_prey else 1.6)
		beam.spot = beam.spot.move_toward(goal, pace * delta)
		if beam.spot.distance_to(at) < radius and not is_hidden:
			is_lit = true
	var change: float = -_number("seen.fade_per_s")
	if is_hidden:
		change = -_number("seen.smoke_per_s")
	elif is_lit:
		change = _number("seen.lit_per_s")
	elif not has_transponder and _is_drone_near():
		change = _number("seen.near_drone_per_s")
	exposure = clampf(exposure + change * delta, 0.0, 1.0)
	if is_certain() and not _was_seen:
		_was_seen = true
		seen.emit()
	elif exposure <= 0.05 and _was_seen:
		_was_seen = false
		lost_sight.emit()


func _is_drone_near() -> bool:
	var reach: float = _number("seen.near_drone_m")
	return drones.any(func(drone: Drone) -> bool: return drone.at.distance_to(at) < reach)


# --- Drones


func _send_drones() -> void:
	if _waves_sent >= course.drone_waves.size() or at.x < course.drone_waves[_waves_sent].x:
		return
	var count: int = course.drone_waves[_waves_sent].y
	if has_transponder:
		count = floori(count * _number("transponder.drones"))
	for index: int in count:
		var drone: Drone = Drone.new()
		drone.side = 1.0 if index % 2 == 0 else -1.0
		drone.at = Vector2(
			at.x + _number("drone.ahead_m") + index * 12.0,
			drone.side * _random.randf_range(0.2, 0.9) * course.half_width
		)
		drone.velocity = Vector2(-10.0, 0.0)
		drone.battery = _number("drone.battery_s")
		drone.last_seen = at
		drone.until_shot = _random.randf_range(0.6, _number("drone.rest_s"))
		drones.append(drone)
	_waves_sent += 1
	if count > 0:
		drones_came.emit()


func _fly_drone(drone: Drone, delta: float) -> void:
	drone.battery -= delta
	if drone.battery <= 0.0 or drone.at.x < at.x - 200.0:
		drones.erase(drone)
		return
	var bait: Mark = _nearest_flare(drone.at)
	drone.is_hunting = bait != null or is_certain()
	if bait != null:
		drone.last_seen = bait.at
	elif is_certain():
		drone.last_seen = at
	var goal: Vector2 = drone.last_seen
	if drone.is_hunting:
		var keep: float = _number("drone.keep_m")
		goal += Vector2(-keep * 0.5, drone.side * keep)
	else:
		# It searches: ahead of where it lost them, swinging from side to side.
		var swing: float = sin(seconds * 0.8 + drone.side) * course.half_width * 0.6
		goal = Vector2(at.x + 60.0, swing * drone.side)
	var speed: float = _number("drone.speed_mps")
	var wanted: Vector2 = ((goal - drone.at) * 1.4).limit_length(speed)
	drone.velocity = drone.velocity.move_toward(wanted, _number("drone.accel_mps2") * delta)
	drone.at += drone.velocity * delta
	_aim_drone(drone, delta)


func _aim_drone(drone: Drone, delta: float) -> void:
	drone.until_shot -= delta
	if not drone.is_hunting or drone.until_shot > 0.0:
		return
	if drone.at.distance_to(drone.last_seen) > _number("drone.fire_m"):
		return
	if drone.shots_left <= 0:
		drone.shots_left = _tuning.integer("flight.drone.burst")
	drone.shots_left -= 1
	drone.until_shot = _number("drone.burst_gap_s")
	if drone.shots_left <= 0:
		drone.until_shot = _number("drone.rest_s") * _random.randf_range(0.8, 1.2)
	var speed: float = _number("drone.shot_mps")
	var goal: Vector2 = drone.last_seen
	if goal == at:
		goal += velocity * (drone.at.distance_to(at) / speed)
	var error: float = _number("drone.aim_error_m")
	goal += Vector2.from_angle(_random.randf() * TAU) * _random.randf() * error
	var shot: Shot = Shot.new()
	shot.at = drone.at
	shot.velocity = drone.at.direction_to(goal) * speed
	shot.life = _number("drone.shot_life_s")
	shots.append(shot)
	shot_fired.emit(drone.at)


func _nearest_flare(from: Vector2) -> Mark:
	var best: Mark = null
	var nearest: float = _number("flare.draws_m")
	for flare: Mark in flares:
		if flare.at.distance_to(from) < nearest:
			nearest = flare.at.distance_to(from)
			best = flare
	return best


func _fly_shots(delta: float) -> void:
	for shot: Shot in shots.duplicate():
		var from: Vector2 = shot.at
		shot.at += shot.velocity * delta
		shot.life -= delta
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(at, from, shot.at)
		if closest.distance_to(at) < _number("craft.radius_m"):
			shots.erase(shot)
			_hurt(_number("drone.shot_damage"))
		elif shot.life <= 0.0:
			shots.erase(shot)


# --- The guns of the Line


func _shell(delta: float) -> void:
	var to_line: float = course.line - at.x
	if to_line < _number("guns.from_line_m") and to_line > -_number("guns.to_line_m"):
		if not _knows_line:
			_knows_line = true
			line_ahead.emit()
		_until_shell -= delta
		if _until_shell <= 0.0:
			var aim: float = _number("transponder.guns") if has_transponder else 1.0
			_until_shell = _number("guns.every_s") * aim
			var shell: Mark = Mark.new()
			shell.life = _number("guns.delay_s")
			var error: float = _number("guns.error_m") * (1.0 if is_hidden else 0.6) * aim
			shell.at = at + velocity * shell.life
			shell.at += Vector2.from_angle(_random.randf() * TAU) * _random.randf() * error
			shells.append(shell)
	for shell: Mark in shells.duplicate():
		if shell.life - delta <= 0.0:
			shell_burst.emit(shell.at)
			if shell.at.distance_to(at) < _number("guns.radius_m"):
				_hurt(_number("guns.damage"))
	_age(shells, delta)


func _age(marks: Array[Mark], delta: float) -> void:
	for mark: Mark in marks.duplicate():
		mark.life -= delta
		if mark.life <= 0.0:
			marks.erase(mark)


func _number(key: String) -> float:
	return _tuning.number("flight." + key)
