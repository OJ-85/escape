class_name RiverPatrol
extends HumanMachine
## A patrol craft of the Authority: follows its round with a lamp on the bow, comes to look at
## engines it hears, and shoots at a boat that it is certain of. It loses whoever gets a barge
## or a reed bed between them. The node turns with the lamp, and only the hull with the boat.

var motor: BoatMotor = null
var gun: HumanGun = null
## Pushed by the same water as everybody.
var current: Vector2 = Vector2.ZERO

var _goal: Vector2 = Vector2.INF
var _search: float = 0.0
## Seconds for which the shore has told it where the boat is.
var _called: float = 0.0
var _sweep: float = 0.0
var _way: float = 1.0
var _numbers: TuningTable = Content.tuning(&"river")

@onready var _hull: BoatLook = $Hull


func apply_def() -> void:
	super()
	motor = BoatMotor.new(_numbers.table("patrol.handling"))
	motor.heading = global_rotation
	gun = HumanGun.new($WeaponShooter as WeaponShooter, traits)


func set_course(stops: PackedVector2Array) -> void:
	route = stops
	_goal = next_on_route()
	if _goal.is_finite():
		motor.heading = global_position.angle_to_point(_goal)
		global_rotation = motor.heading


## The shore says where the boat is and how it moves. It goes for the place where it can meet it,
## and gives its engine everything.
func summon(at: Vector2, way: Vector2) -> void:
	if not is_powered:
		return
	_called = _numbers.number("patrol.called_seconds")
	_search = _numbers.number("patrol.search_seconds")
	var pace: float = Units.m(_numbers.table("patrol.handling")["full_mps"] as float)
	var seconds: float = global_position.distance_to(at) / (pace + way.length())
	_goal = at + way * minf(seconds, _numbers.number("patrol.lead_seconds"))


func is_calm() -> bool:
	return super() and _search <= 0.0


## An engine that is not one of theirs.
func hear(noise: NoiseEvent, _loudness: float) -> void:
	if is_powered and alert != Alert.CERTAIN and _called <= 0.0:
		_search = _numbers.number("patrol.search_seconds")
		_goal = noise.position


func _work(delta: float) -> void:
	_search -= delta
	_called -= delta
	motor.full_scale = _numbers.number("patrol.called_speed") if _called > 0.0 else 1.0
	var gear: BoatMotor.Gear = BoatMotor.Gear.SLOW
	var is_sure: bool = alert == Alert.CERTAIN
	if is_sure:
		_search = _numbers.number("patrol.search_seconds")
		if _called <= 0.0:
			_goal = senses.last_known
		gear = BoatMotor.Gear.FULL
	var left: float = Units.to_metres(global_position.distance_to(_goal)) if _has_goal() else 0.0
	if _called > 0.0:
		var is_there: bool = left < _numbers.number("patrol.arrive_m")
		gear = BoatMotor.Gear.DRIFT if is_there else BoatMotor.Gear.FULL
	elif is_sure and senses.sees_target and left < _numbers.number("patrol.close_m"):
		gear = BoatMotor.Gear.DRIFT
	elif not is_sure and left < _numbers.number("patrol.arrive_m"):
		# At a place where it heard something it waits, and looks around.
		gear = BoatMotor.Gear.DRIFT
		if _search <= 0.0:
			_goal = next_on_route()
	_steer(gear, delta)
	_look(delta)
	_shoot(delta)


func _has_goal() -> bool:
	return _goal.is_finite()


func _steer(gear: BoatMotor.Gear, delta: float) -> void:
	var wish: Vector2 = Vector2.ZERO
	if _has_goal() and gear != BoatMotor.Gear.DRIFT:
		wish = Vector2.from_angle(_free_way(global_position.angle_to_point(_goal)))
	velocity = motor.step(wish, gear, current, delta)
	if move_and_slide():
		motor.stop_against(get_last_slide_collision().get_normal())
	_hull.global_rotation = motor.heading
	_hull.show_way(motor, velocity)


## The way to go for a goal in this direction. It feels its way around barges and banks.
func _free_way(wanted: float) -> float:
	var reach: float = _numbers.number("patrol.feeler_m")
	var best: float = wanted
	var most: float = -INF
	for degrees: float in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0]:
		var angle: float = wanted + deg_to_rad(degrees)
		var score: float = Units.to_metres(_clear_water(angle, reach)) - absf(degrees) * 0.03
		if score > most:
			most = score
			best = angle
	return best


func _clear_water(angle: float, reach_m: float) -> float:
	var to: Vector2 = global_position + Vector2.from_angle(angle) * Units.m(reach_m)
	var mask: int = Layers.mask([Layers.Category.SOLID, Layers.Category.LOW], level())
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position, to, mask
	)
	var found: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return Units.m(reach_m) if found.is_empty() else global_position.distance_to(found["position"])


## The lamp swings to and fro over the bow, or stays on whoever it found.
func _look(delta: float) -> void:
	var towards: float = motor.heading
	var pace: float = def.turn_speed_dps
	if alert != Alert.CALM:
		towards = global_position.angle_to_point(senses.last_known)
	else:
		if _search > 0.0 and _has_goal():
			# It looks for what it heard, also when it lies right beside it.
			towards = global_position.angle_to_point(_goal)
		var half: float = _numbers.number("patrol.sweep_degrees") / 2.0
		_sweep += _numbers.number("patrol.sweep_dps") * _way * delta
		if absf(_sweep) >= half:
			_sweep = clampf(_sweep, -half, half)
			_way = -signf(_sweep)
		towards += deg_to_rad(_sweep)
	global_rotation = rotate_toward(global_rotation, towards, deg_to_rad(pace) * delta)


func _shoot(delta: float) -> void:
	var on_target: bool = alert == Alert.CERTAIN and senses.sees_target
	if on_target:
		var off: float = angle_difference(
			global_rotation, global_position.angle_to_point(senses.last_known)
		)
		on_target = absf(off) < deg_to_rad(8.0)
	gun.advance(delta, on_target, senses.last_known)
	look.aim_at(clear_distance(global_rotation, gun.def.range_m), gun.steadiness)
