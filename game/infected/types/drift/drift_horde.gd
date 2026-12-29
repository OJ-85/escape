class_name DriftHorde
extends Node
## The Drift: 20 to 60 infected that move as one body along a shared flow field. It wanders
## from place to place, follows whoever it sees, and turns towards loud noises.

enum Mind { ROAM, LURED, HUNT }

const GROUP: StringName = &"drift_hordes"
const DEF: StringName = &"enemy.drift"

var mind: Mind = Mind.ROAM
var members: Array[Infected] = []
## Places it visits in turn. When none are left it picks its own.
var route: Array[Vector2] = []
## Time it still waits for the last of its members before it sets off.
var gather_seconds: float = 0.0
## Where it wants to go.
var goal: Vector2 = Vector2.INF

var _def: EnemyDef = Content.enemies.get_def(DEF) as EnemyDef
var _field: DriftField = null
var _next_field: DriftField = null
var _mean_distance: float = 0.0
var _until_check: float = 0.0
var _mind_seconds: float = 0.0
var _lure_loudness: float = 0.0
var _prey: Node2D = null


## Puts a body without a horde into the nearest one that has room, or into a new one.
static func join(body: Infected) -> DriftHorde:
	var best: DriftHorde = null
	var def: EnemyDef = Content.enemies.get_def(DEF) as EnemyDef
	var best_distance: float = Units.m(def.param("join_m"))
	for node: Node in body.get_tree().get_nodes_in_group(GROUP):
		var horde: DriftHorde = node as DriftHorde
		var distance: float = horde.centre().distance_to(body.global_position)
		if horde.members.size() < roundi(def.param("size_max")) and distance < best_distance:
			best = horde
			best_distance = distance
	if best == null:
		best = DriftHorde.new()
		best.gather_seconds = def.param("gather_seconds")
		best.members.append(body)
		WorldRoot.current(body.get_tree()).add_child(best)
	else:
		best.members.append(body)
	return best


## The horde a body belongs to, or null while it has none.
static func of(body: Infected) -> DriftHorde:
	for node: Node in body.get_tree().get_nodes_in_group(GROUP):
		if body in (node as DriftHorde).members:
			return node as DriftHorde
	return null


func _enter_tree() -> void:
	add_to_group(GROUP)


func leave(body: Infected) -> void:
	members.erase(body)


## The member nearest to the middle, so that the point is always on open ground.
func centre() -> Vector2:
	var middle: Vector2 = Vector2.ZERO
	var count: int = 0
	for member: Infected in members:
		if is_instance_valid(member):
			middle += member.global_position
			count += 1
	middle /= maxi(count, 1)
	var best: Vector2 = middle
	var best_distance: float = INF
	for member: Infected in members:
		if not is_instance_valid(member):
			continue
		var distance: float = member.global_position.distance_squared_to(middle)
		if distance < best_distance:
			best = member.global_position
			best_distance = distance
	return best


func flow_at(member: Infected) -> Vector2:
	if _field == null or gather_seconds > 0.0:
		return Vector2.ZERO
	return _field.direction_at(member.global_position)


## Those in front wait a little and those behind hurry, which keeps the body together.
func speed_of(member: Infected) -> float:
	var speed: float = _def.wander_speed_mps
	if mind == Mind.LURED:
		speed = _def.investigate_speed_mps
	elif mind == Mind.HUNT:
		speed = _def.chase_speed_mps
	if _field == null:
		return speed
	var behind: float = _field.distance_at(member.global_position) - _mean_distance
	return speed * clampf(1.0 + behind / _def.param("spread_m"), 0.55, 1.4)


## One of them sees prey, so all of them go. Returns whether that is news.
func alarm(prey: Node2D) -> bool:
	var is_news: bool = mind != Mind.HUNT
	_prey = prey
	_set_mind(Mind.HUNT)
	_head_for(prey.global_position)
	return is_news


## A loud noise turns the horde, even off a hunt whose prey is out of sight.
func hear(noise: NoiseEvent, loudness: float) -> void:
	if loudness >= _def.param("lure_loudness"):
		lure(noise.position, loudness)


func lure(point: Vector2, loudness: float) -> void:
	if mind == Mind.HUNT and _sees_prey():
		return
	# Every member reports the same noise, and the nearest of them counts.
	if mind == Mind.LURED and loudness < _lure_loudness and _mind_seconds < 1.0:
		return
	_set_mind(Mind.LURED)
	_lure_loudness = loudness
	_head_for(point)


func _physics_process(delta: float) -> void:
	for index: int in range(members.size() - 1, -1, -1):
		if not is_instance_valid(members[index]) or members[index].is_queued_for_deletion():
			members.remove_at(index)
	if members.is_empty():
		queue_free()
		return
	_mind_seconds += delta
	if gather_seconds > 0.0 and mind == Mind.ROAM:
		gather_seconds -= delta
		return
	gather_seconds = 0.0
	_work_on_field()
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = _def.param("check_seconds")
		_check()


func _work_on_field() -> void:
	if _next_field == null:
		return
	_next_field.advance(roundi(_def.param("cells_per_frame")))
	if _next_field.is_ready:
		_field = _next_field
		_next_field = null


func _check() -> void:
	_measure()
	match mind:
		Mind.HUNT:
			if _sees_prey():
				_mind_seconds = 0.0
				_head_for(_prey.global_position)
			elif _mind_seconds > _def.memory_seconds:
				_set_mind(Mind.ROAM)
		Mind.LURED:
			# It stays a while where the noise was.
			if _has_arrived() and _mind_seconds > _def.param("lure_seconds"):
				_set_mind(Mind.ROAM)
			elif _mind_seconds > _def.param("give_up_seconds"):
				_set_mind(Mind.ROAM)
	if mind == Mind.ROAM and (not goal.is_finite() or _has_arrived()):
		_head_for(route.pop_front() as Vector2 if not route.is_empty() else _somewhere())


func _measure() -> void:
	if _field == null:
		return
	var sum: float = 0.0
	var count: int = 0
	for member: Infected in members:
		var distance: int = _field.distance_at(member.global_position)
		if distance != DriftField.NONE:
			sum += distance
			count += 1
	_mean_distance = sum / maxi(count, 1)


func _has_arrived() -> bool:
	return _next_field == null and _field != null and _mean_distance <= _def.param("arrive_m")


func _set_mind(to: Mind) -> void:
	if to != Mind.HUNT:
		_prey = null
	if to == Mind.ROAM:
		# Back to its way, which it had not finished.
		goal = Vector2.INF
	mind = to
	_mind_seconds = 0.0


func _sees_prey() -> bool:
	if not is_instance_valid(_prey):
		return false
	for member: Infected in members:
		if is_instance_valid(member) and member.perception.sees_target:
			return true
	return false


func _head_for(point: Vector2) -> void:
	if goal.is_finite() and goal.distance_to(point) < Units.m(_def.param("repath_m")):
		return
	goal = point
	_next_field = DriftField.new(
		WorldRoot.current(get_tree()), centre(), point, LevelBody.level_of(members[0])
	)


func _somewhere() -> Vector2:
	var random: RandomNumberGenerator = Rng.stream(&"drift")
	var distance: float = Units.m(_def.param("wander_m"))
	return centre() + Vector2.from_angle(random.randf() * TAU) * distance
