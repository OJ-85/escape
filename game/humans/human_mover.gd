class_name HumanMover
extends RefCounted
## Moves one person or drone: paths on their own height level, doors, avoidance and turning. People
## can walk one way and face another.

var moving: bool = false
var goal: Vector2 = Vector2.ZERO

var _body: HumanUnit = null
var _ways: Array[Layers.NavKind] = []
var _agent: NavigationAgent2D = null
var _tuning: TuningTable = Content.tuning(&"humans")
var _speed_mps: float = 0.0
var _arrive: float = 0.0
var _facing: Vector2 = Vector2.INF
var _stuck_from: Vector2 = Vector2.ZERO
var _stuck_seconds: float = 0.0
## The avoidance result arrives by signal, and only counts if this step asked for it.
var _awaiting_avoidance: bool = false


func _init(
	body: HumanUnit, agent: NavigationAgent2D, ways: Array[Layers.NavKind] = [Layers.NavKind.WALK]
) -> void:
	_body = body
	_ways = ways
	_agent = agent
	_agent.velocity_computed.connect(_on_velocity_computed)


func apply_def(def: EnemyDef) -> void:
	_agent.radius = Units.m(def.radius_m)
	_agent.max_speed = Units.m(def.chase_speed_mps)
	_agent.neighbor_distance = Units.m(_tuning.number("move.neighbour_m"))
	_agent.max_neighbors = _tuning.integer("move.max_neighbours")


func apply_level(level: Layers.Level) -> void:
	_agent.navigation_layers = 0
	for way: Layers.NavKind in _ways:
		_agent.navigation_layers |= Layers.nav_bit(way, level)
	_agent.avoidance_layers = 1 << level
	_agent.avoidance_mask = 1 << level


## Heads for a point. Cheap to call often: the path is only searched again once the point has
## moved enough to matter.
func go_to(point: Vector2, speed_mps: float, arrive_m: float = -1.0) -> void:
	_speed_mps = speed_mps
	_arrive = Units.m(arrive_m if arrive_m >= 0.0 else _tuning.number("move.arrive_m"))
	if moving and goal.distance_to(point) < Units.m(_tuning.number("move.repath_m")):
		return
	moving = true
	goal = point
	_agent.target_position = point
	_stuck_from = _body.global_position
	_stuck_seconds = 0.0


func stop() -> void:
	moving = false


## Turns towards a point, also while walking elsewhere. Vector2.INF looks where it walks.
func face(point: Vector2) -> void:
	_facing = point


func is_facing(point: Vector2, degrees: float) -> bool:
	var towards: float = _body.global_position.angle_to_point(point)
	return absf(angle_difference(_body.global_rotation, towards)) <= deg_to_rad(degrees)


func step(delta: float, speed_scale: float) -> void:
	_awaiting_avoidance = false
	var wanted: Vector2 = Vector2.ZERO
	if moving:
		wanted = _direction() * Units.m(_speed_mps) * speed_scale
		if moving and speed_scale > 0.0:
			_check_stuck(delta)
	var change: float = Units.m(_body.def.acceleration_mps2) * delta
	_body.velocity = _body.velocity.move_toward(wanted, change)
	_turn(delta)
	if _body.velocity.is_zero_approx():
		_agent.velocity = Vector2.ZERO
		return
	_awaiting_avoidance = true
	_agent.velocity = _body.velocity


func _on_velocity_computed(safe_velocity: Vector2) -> void:
	if not _awaiting_avoidance or not _body.is_inside_tree():
		return
	_awaiting_avoidance = false
	_body.velocity = safe_velocity
	_body.move_and_slide()
	if moving and _body is Human:
		_open_doors()


## Towards the next corner of the path. Clears `moving` on arrival.
func _direction() -> Vector2:
	var at: Vector2 = _body.global_position
	if at.distance_to(goal) <= _arrive:
		moving = false
		return Vector2.ZERO
	if NavigationServer2D.map_get_iteration_id(_agent.get_navigation_map()) == 0:
		return at.direction_to(goal)
	var next: Vector2 = _agent.get_next_path_position()
	if _agent.is_navigation_finished():
		# As near as it gets.
		moving = false
		return Vector2.ZERO
	return at.direction_to(next)


## Gives up on a goal that a locked door or a crowd keeps it from.
func _check_stuck(delta: float) -> void:
	_stuck_seconds += delta
	if _body.global_position.distance_to(_stuck_from) > Units.m(_tuning.number("move.stuck_m")):
		_stuck_from = _body.global_position
		_stuck_seconds = 0.0
	elif _stuck_seconds >= _tuning.number("move.stuck_s"):
		moving = false


func _open_doors() -> void:
	for index: int in _body.get_slide_collision_count():
		var door: MapDoor = _body.get_slide_collision(index).get_collider() as MapDoor
		if door != null:
			door.open()


func _turn(delta: float) -> void:
	var towards: Vector2 = Vector2.ZERO
	if _facing != Vector2.INF:
		towards = _facing - _body.global_position
	elif moving:
		towards = _body.velocity
	if towards.length_squared() > 1.0:
		_body.global_rotation = rotate_toward(
			_body.global_rotation, towards.angle(), deg_to_rad(_body.def.turn_speed_dps) * delta
		)
