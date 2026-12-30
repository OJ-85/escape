class_name InfectedMover
extends RefCounted
## Moves one infected: paths on its own height level, avoidance, turning and knockback.
## Nearby infected slide along walls and avoid each other. Distant ones take cheaper steps.

var moving: bool = false

var _body: Infected = null
var _agent: NavigationAgent2D = null
var _tuning: TuningTable = Content.tuning(&"infected")
var _goal: Vector2 = Vector2.ZERO
var _speed_mps: float = 0.0
var _arrive: float = 0.0
var _facing: Vector2 = Vector2.INF
var _push: Vector2 = Vector2.ZERO
var _push_left: float = 0.0
var _stuck_from: Vector2 = Vector2.ZERO
var _stuck_seconds: float = 0.0
## The avoidance result arrives by signal, and only counts if this step asked for it.
var _awaiting_avoidance: bool = false


func _init(body: Infected, agent: NavigationAgent2D) -> void:
	_body = body
	_agent = agent
	_agent.velocity_computed.connect(_on_velocity_computed)


func apply_def(def: EnemyDef) -> void:
	_agent.radius = Units.m(def.radius_m)
	_agent.max_speed = Units.m(maxf(def.chase_speed_mps, def.attack_lunge_mps))
	_agent.neighbor_distance = Units.m(_tuning.number("move.neighbour_m"))
	_agent.max_neighbors = _tuning.integer("move.max_neighbours")


func apply_level(level: Layers.Level) -> void:
	_agent.navigation_layers = Layers.nav_bit(Layers.NavKind.WALK, level)
	_agent.avoidance_layers = 1 << level
	_agent.avoidance_mask = 1 << level


## Heads for a point. Cheap to call often: the path is only searched again once the point has
## moved enough to matter, which is further for a distant goal.
func go_to(point: Vector2, speed_mps: float, arrive_m: float = -1.0) -> void:
	_speed_mps = speed_mps
	_arrive = Units.m(arrive_m if arrive_m >= 0.0 else _tuning.number("move.arrive_m"))
	_facing = Vector2.INF
	var slack: float = (
		Units.m(_tuning.number("move.repath_m"))
		+ _body.global_position.distance_to(point) * _tuning.number("move.repath_share")
	)
	if moving and _goal.distance_to(point) < slack:
		return
	moving = true
	_goal = point
	_agent.target_position = point
	_stuck_from = _body.global_position
	_stuck_seconds = 0.0


func stop() -> void:
	moving = false


## Turns towards a point while standing.
func face(point: Vector2) -> void:
	_facing = point


## Moves straight ahead without a path, for an attack.
func lunge(speed_mps: float) -> void:
	moving = false
	_body.velocity = Vector2.from_angle(_body.global_rotation) * Units.m(speed_mps)


func knock_back(direction: Vector2, metres: float) -> void:
	_push_left = _tuning.number("move.knockback_s")
	_push = direction.normalized() * Units.m(metres) / _push_left


## For one that arrives from a ladder or a leap right on top of its prey. From the same spot no
## blow lands, so it ends up beside them.
func step_aside(prey: Node2D) -> void:
	var room: float = Units.m(_tuning.number("move.elbow_room_m"))
	if prey == null or _body.global_position.distance_to(prey.global_position) >= room / 2.0:
		return
	var circle: CircleShape2D = CircleShape2D.new()
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.collision_mask = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP], LevelBody.level_of(_body)
	)
	# On a narrow ledge it squeezes in.
	for share: float in [1.0, 0.6]:
		circle.radius = Units.m(_body.def.radius_m) * share
		for eighth: int in 8:
			var way: Vector2 = Vector2.from_angle(_body.global_rotation + eighth * TAU / 8.0)
			query.transform = Transform2D(0.0, prey.global_position + way * room * share)
			if _body.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
				_body.global_position = prey.global_position + way * room * share
				_body.global_rotation = (-way).angle()
				return


func step(delta: float, speed_scale: float) -> void:
	_awaiting_avoidance = false
	if _push_left > 0.0:
		# Only the part of this step that the push still lasts, so its length is exact.
		var share: float = minf(_push_left, delta) / delta
		_push_left -= delta
		_slide(_push * share, delta)
		_body.velocity = Vector2.ZERO
		return
	var wanted: Vector2 = Vector2.ZERO
	if moving:
		wanted = _direction() * Units.m(_speed_mps) * speed_scale
		if moving and speed_scale > 0.0:
			_check_stuck(delta)
	var change: float = Units.m(_body.def.acceleration_mps2) * delta
	var velocity: Vector2 = _body.velocity.move_toward(wanted, change)
	_body.velocity = velocity
	_turn(delta)
	var full: bool = _body.detail == InfectedSystem.Detail.FULL
	if _agent.avoidance_enabled != full:
		_agent.avoidance_enabled = full
	if velocity.is_zero_approx():
		if full:
			_agent.velocity = Vector2.ZERO
	elif full:
		if _body.cuts_off_runners:
			# The limit is for its usual speed, and would undo what makes it faster.
			_agent.max_speed = maxf(_agent.max_speed, velocity.length())
		_awaiting_avoidance = true
		_agent.velocity = velocity
	elif _body.detail == InfectedSystem.Detail.REDUCED:
		_slide(velocity, delta)
	elif moving:
		# Far away it glides along its path, which never crosses a wall, and stops at corners
		# instead of cutting them.
		var next: Vector2 = _agent.get_next_path_position()
		_body.global_position = _body.global_position.move_toward(next, velocity.length() * delta)


func _on_velocity_computed(safe_velocity: Vector2) -> void:
	if not _awaiting_avoidance or not _body.is_inside_tree():
		return
	_awaiting_avoidance = false
	_body.velocity = safe_velocity
	_body.move_and_slide()


func _slide(velocity: Vector2, delta: float) -> void:
	var hit: KinematicCollision2D = _body.move_and_collide(velocity * delta)
	if hit != null:
		_body.move_and_collide(hit.get_remainder().slide(hit.get_normal()))


## Towards the next corner of the path. Clears `moving` on arrival.
func _direction() -> Vector2:
	var at: Vector2 = _body.global_position
	if at.distance_to(_goal) <= _arrive:
		moving = false
		return Vector2.ZERO
	if NavigationServer2D.map_get_iteration_id(_agent.get_navigation_map()) == 0:
		return at.direction_to(_goal)
	var next: Vector2 = _agent.get_next_path_position()
	if _agent.is_navigation_finished():
		if _body.detail == InfectedSystem.Detail.MINIMAL:
			moving = false
			return Vector2.ZERO
		# The path ends as close as it can get. Press on: they pile up against what is in the way.
		return at.direction_to(_goal)
	return at.direction_to(next)


## Gives up on a goal that a wall or a crowd keeps it from.
func _check_stuck(delta: float) -> void:
	_stuck_seconds += delta
	if _body.global_position.distance_to(_stuck_from) > Units.m(_tuning.number("move.stuck_m")):
		_stuck_from = _body.global_position
		_stuck_seconds = 0.0
	elif _stuck_seconds >= _tuning.number("move.stuck_s"):
		moving = false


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
