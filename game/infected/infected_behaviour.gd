class_name InfectedBehaviour
extends RefCounted
## Decides what one infected does. A type that needs more than numbers extends this script,
## overrides what differs, and names itself in its definition's `behaviour` field.
##
## `think` runs a few times a second and makes decisions. `act` runs on every movement step
## and only does what must be smooth.

enum AttackPhase { WINDUP, ACTIVE, RECOVER }

## What is left of its certainty while something bars the way.
const DOGGED: float = 0.5

var body: Infected = null
var tuning: TuningTable = Content.tuning(&"infected")
## Seconds in the current state.
var state_seconds: float = 0.0

var _timer: float = 0.0
var _looking: bool = false
## A closed door it is beating on, or null.
var _obstacle: Node2D = null
## How long it has stood still in a chase without knowing where to go.
var _seconds_lost: float = 0.0
## What bars the way to its prey and can be broken, or null. Unlike `_obstacle` it outlasts a blow.
var _barrier: Node2D = null
## Out of the barrier, towards the side it stands on.
var _barrier_normal: Vector2 = Vector2.ZERO
## Where the prey was thought to be when the barrier was found.
var _barrier_goal: Vector2 = Vector2.ZERO
## Whether it has started to walk since the chase began or went on.
var _has_set_out: bool = false
var _phase: AttackPhase = AttackPhase.WINDUP
## How much longer hits can still hold up the blow under way.
var _delay_left: float = 0.0


func setup(infected: Infected) -> void:
	body = infected


## Whether the player runs into it. Not while it is in the air or on its belly.
func is_in_the_way() -> bool:
	return not body.is_crawling()


## Until the blow it is winding up lands, or INF when none is under way.
func seconds_to_blow() -> float:
	var winds_up: bool = body.state == Infected.State.ATTACK and _phase == AttackPhase.WINDUP
	return _timer if winds_up else INF


## What the rest of the attack takes, or 0 when that is not known yet.
func seconds_after_blow() -> float:
	return body.def.attack_active_s + body.def.attack_recover_s


func attack_animation() -> StringName:
	return &"attack"


## Speed of the chase in metres per second. Called often.
func chase_speed() -> float:
	return body.def.chase_speed_mps


## Whether to start an attack on a target it sees.
func can_attack(target: Node2D) -> bool:
	var offset: Vector2 = target.global_position - body.global_position
	var lead: Vector2 = _lead(target, body.def.attack_windup_s)
	return _is_in_reach(offset) or (lead != Vector2.ZERO and _is_in_reach(offset + lead))


func _is_in_reach(offset: Vector2) -> bool:
	var reach: float = Units.m(body.def.attack_range_m)
	if body.is_crawling():
		reach *= tuning.number("crawl.reach")
	if offset.length() > reach:
		return false
	return absf(angle_difference(body.global_rotation, offset.angle())) < PI / 4.0


## Called once after every change of state.
func enter(state: Infected.State) -> void:
	state_seconds = 0.0
	_looking = false
	match state:
		Infected.State.DORMANT:
			body.mover.stop()
			body.perception.forget()
			_timer = _random(0.0, tuning.number("dormant.wake_spread_s"))
		Infected.State.IDLE:
			body.mover.stop()
			_timer = _random(tuning.number("idle.pause_min_s"), tuning.number("idle.pause_max_s"))
		Infected.State.CHASE:
			_has_set_out = false
			_seconds_lost = 0.0
		Infected.State.ATTACK:
			body.mover.stop()
			_phase = AttackPhase.WINDUP
			_timer = body.def.attack_windup_s
			_delay_left = tuning.number("strike_delay_limit_s")
			body.play(body.def.sound_attack)
			Events.combat.attack_started.emit(body, body.def.id)
		Infected.State.STAGGER, Infected.State.DEAD:
			body.mover.stop()


func think(delta: float) -> void:
	match body.state:
		Infected.State.DORMANT:
			_think_dormant(delta)
		Infected.State.IDLE:
			_think_idle(delta)
		Infected.State.INVESTIGATE:
			_think_investigate(delta)
		Infected.State.CHASE:
			_think_chase(delta)


func act(delta: float) -> void:
	state_seconds += delta
	body.perception.quiet_seconds += delta
	match body.state:
		Infected.State.ATTACK:
			_act_attack(delta)
		Infected.State.STAGGER:
			_timer -= delta
			if _timer <= 0.0:
				resume_hunt()


func hear(noise: NoiseEvent, loudness: float) -> void:
	match body.state:
		Infected.State.DORMANT:
			if loudness >= body.def.wake_loudness:
				investigate(noise.position)
		Infected.State.IDLE, Infected.State.INVESTIGATE:
			investigate(noise.position)
		Infected.State.CHASE, Infected.State.ATTACK, Infected.State.STAGGER:
			if not body.perception.sees_target:
				body.perception.last_known = noise.position
				body.perception.quiet_seconds = 0.0


func investigate(point: Vector2) -> void:
	# A little spread, so a crowd does not fight over one spot.
	var angle: float = _random(0.0, TAU)
	var spread: float = Units.m(_random(0.0, tuning.number("investigate.spread_m")))
	body.set_state(Infected.State.INVESTIGATE)
	state_seconds = 0.0
	_looking = false
	body.mover.go_to(point + Vector2.from_angle(angle) * spread, body.def.investigate_speed_mps)


func stagger(seconds: float) -> void:
	body.set_state(Infected.State.STAGGER)
	_timer = seconds


## A hit during the wind-up puts the blow off for a moment, but not for ever.
func delay_attack(seconds: float) -> void:
	if _phase != AttackPhase.WINDUP:
		return
	var given: float = minf(seconds, _delay_left)
	_delay_left -= given
	_timer += given
	if body.rig() != null:
		body.rig().delay_swing(given)


## Back to the chase after an interruption, or to looking around when the prey is gone.
func resume_hunt() -> void:
	if body.perception.valid_target() != null and body.perception.awareness > 0.0:
		body.set_state(Infected.State.CHASE)
	else:
		body.set_state(Infected.State.IDLE)


func _think_dormant(delta: float) -> void:
	if body.def.dormant_by_day and _is_bedtime():
		return
	# Each wakes in its own time once the sun is down.
	_timer -= delta
	if _timer <= 0.0 and body.def.dormant_by_day:
		body.set_state(Infected.State.IDLE)


func _think_idle(delta: float) -> void:
	if _notice(delta) or body.mover.moving:
		return
	var home: Vector2 = body.home
	if body.def.dormant_by_day and _is_bedtime():
		var near: float = tuning.number("move.home_arrive_m")
		if state_seconds > 1.0 and body.global_position.distance_to(home) <= Units.m(near) * 1.5:
			body.set_state(Infected.State.DORMANT)
		else:
			body.mover.go_to(home, body.def.wander_speed_mps, near)
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = _random(tuning.number("idle.pause_min_s"), tuning.number("idle.pause_max_s"))
		var reach: float = Units.m(tuning.number("idle.wander_radius_m"))
		var offset: Vector2 = Vector2.from_angle(_random(0.0, TAU)) * _random(0.0, reach)
		body.mover.go_to(home + offset, body.def.wander_speed_mps)


func _think_investigate(delta: float) -> void:
	if _notice(delta):
		return
	if _looking:
		_timer -= delta
		# Looks one way, then the other.
		var side: float = 1.0 if _timer > tuning.number("investigate.look_s") / 2.0 else -1.0
		var angle: float = body.global_rotation + side * PI / 3.0
		body.mover.face(body.global_position + Vector2.from_angle(angle) * Units.PER_METRE)
		if _timer <= 0.0:
			body.set_state(Infected.State.IDLE)
	elif not body.mover.moving or state_seconds > tuning.number("investigate.give_up_s"):
		body.mover.stop()
		_looking = true
		_timer = tuning.number("investigate.look_s")


func _think_chase(delta: float) -> void:
	var sense: InfectedPerception = body.perception
	sense.look(delta)
	if sense.sees_target:
		_seconds_lost = 0.0
	var target: Node2D = sense.valid_target()
	if target == null:
		sense.forget()
		body.set_state(Infected.State.IDLE)
		return
	if not sense.sees_target:
		if _find_barrier():
			_seconds_lost = 0.0
			sense.awareness = maxf(sense.awareness, DOGGED)
			_attack_barrier()
			return
		# One that waits behind others at a door is pushed about and may for a moment see no way
		# on. It gives up only when that lasts.
		_seconds_lost = 0.0 if body.mover.moving else _seconds_lost + delta
		var searched: bool = (
			_has_set_out
			and _seconds_lost >= tuning.number("chase.give_up_s")
			and sense.unseen_seconds > tuning.number("sense.track_seconds")
		)
		if searched or sense.unseen_seconds > body.def.memory_seconds:
			sense.awareness = 0.0
			investigate(sense.last_known)
			return
	elif can_attack(target):
		body.set_state(Infected.State.ATTACK)
		return
	# Heard is enough, or nobody would be cut off in the dark.
	if body.cuts_off_runners and sense.quiet_seconds < tuning.number("cut_off.sure_seconds"):
		var away: float = body.global_position.distance_to(target.global_position)
		var seconds: float = away / Units.m(chase_speed() + tuning.number("cut_off.runner_mps"))
		var ahead: Vector2 = _lead(target, seconds)
		if ahead != Vector2.ZERO:
			_has_set_out = true
			body.mover.go_to(target.global_position + ahead, chase_speed())
			return
	var close: float = body.def.attack_range_m * tuning.number("move.stop_share")
	var distance: float = body.global_position.distance_to(sense.last_known)
	if sense.sees_target and distance <= Units.m(close):
		# Near enough, so all that is left is to turn to it.
		body.mover.stop()
		body.mover.face(sense.last_known)
	else:
		_has_set_out = true
		body.mover.go_to(sense.last_known, chase_speed(), close if sense.sees_target else -1.0)


## How far a runner gets in this time. Nothing for those who walk, or when it does not care.
func _lead(target: Node2D, seconds: float) -> Vector2:
	var runner: CharacterBody2D = target as CharacterBody2D
	if not body.cuts_off_runners or runner == null:
		return Vector2.ZERO
	if runner.velocity.length() < Units.m(tuning.number("cut_off.runner_mps")):
		return Vector2.ZERO
	return runner.velocity * minf(seconds, tuning.number("cut_off.most_seconds"))


func _act_attack(delta: float) -> void:
	_timer -= delta
	var target: Node2D = body.perception.valid_target()
	if is_instance_valid(_obstacle):
		target = _obstacle
	if _phase == AttackPhase.WINDUP and target != null:
		var lead: Vector2 = _lead(target, maxf(_timer, 0.0) + body.def.attack_active_s)
		if lead == Vector2.ZERO:
			body.mover.face(target.global_position)
		else:
			# It strikes on the run, or it would never hit anyone from behind.
			body.mover.go_to(target.global_position + lead, chase_speed())
	if _timer > 0.0:
		return
	match _phase:
		AttackPhase.WINDUP:
			_phase = AttackPhase.ACTIVE
			_timer = body.def.attack_active_s
			body.strike()
			var run: float = 0.0
			if target != null and target != _obstacle:
				run = Units.to_metres(_lead(target, 1.0).length())
			body.mover.lunge(body.def.attack_lunge_mps + run)
		AttackPhase.ACTIVE:
			_phase = AttackPhase.RECOVER
			_timer = body.def.attack_recover_s
			body.end_strike()
		AttackPhase.RECOVER:
			_obstacle = null
			resume_hunt()


## Looks for prey. Returns true when that changed what it is doing.
func _notice(delta: float) -> bool:
	var sense: InfectedPerception = body.perception
	sense.look(delta)
	if sense.awareness >= 1.0 and sense.sees_target:
		body.play(body.def.sound_notice)
		body.set_state(Infected.State.CHASE)
		return true
	if sense.sees_target and sense.awareness >= tuning.number("sense.suspicious_at"):
		body.set_state(Infected.State.INVESTIGATE)
		_looking = false
		body.mover.go_to(sense.last_known, body.def.investigate_speed_mps)
		return true
	return false


## Whether something breakable keeps it from its prey, and it still cares. A closed door buys
## time, but only silence makes them forget who went through it.
func _find_barrier() -> bool:
	var sense: InfectedPerception = body.perception
	if sense.quiet_seconds > tuning.number("chase.patience_s"):
		_barrier = null
		return false
	if _barrier != null and not _bars_the_way(_barrier):
		# Broken or opened. It searches behind it as if it had just lost sight.
		_barrier = null
		sense.unseen_seconds = tuning.number("sense.track_seconds")
	if _barrier != null and _barrier_goal.distance_to(sense.last_known) > Units.PER_METRE:
		_barrier = null
	var ahead: Node2D = _door_ahead()
	if ahead != null:
		_barrier = ahead
	elif _barrier == null and not body.mover.moving:
		_barrier = barrier_on_way(sense.last_known)
	if _barrier != null:
		_barrier_goal = sense.last_known
	return _barrier != null


## Gets to work on the barrier, or comes closer first.
func _attack_barrier() -> void:
	var offset: Vector2 = _barrier.global_position - body.global_position
	var reach: float = Units.m(body.def.attack_range_m) * 0.8
	var hit: Dictionary = _solid_between(
		body.global_position, body.global_position + offset.limit_length(reach)
	)
	if _door_ahead() == null and (hit.is_empty() or not _is_breakable(hit["collider"] as Node)):
		body.mover.go_to(_barrier.global_position, chase_speed())
	elif absf(angle_difference(body.global_rotation, offset.angle())) < PI / 4.0:
		_obstacle = _barrier
		body.set_state(Infected.State.ATTACK)
	else:
		body.mover.stop()
		body.mover.face(_barrier.global_position)


## The first thing on the walk to a place that is solid and can be broken: a closed door,
## boards. Null when the way is free. Searches a path, so do not call it for everyone at once.
func barrier_on_way(to: Vector2) -> Node2D:
	var path: PackedVector2Array = NavigationServer2D.map_get_path(
		body.get_world_2d().navigation_map,
		body.global_position,
		to,
		true,
		Layers.nav_bit(Layers.NavKind.WALK, LevelBody.level_of(body))
	)
	var left: float = Units.m(tuning.number("chase.barrier_search_m"))
	for index: int in path.size() - 1:
		var hit: Dictionary = _solid_between(path[index], path[index + 1])
		if not hit.is_empty() and _is_breakable(hit["collider"] as Node):
			_barrier_normal = hit["normal"]
			return hit["collider"] as Node2D
		left -= path[index].distance_to(path[index + 1])
		if left <= 0.0:
			break
	return null


func _solid_between(from: Vector2, to: Vector2) -> Dictionary:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, to, Layers.bit(Layers.Category.SOLID, LevelBody.level_of(body))
	)
	return body.get_world_2d().direct_space_state.intersect_ray(query)


func _is_breakable(thing: Node) -> bool:
	return HealthComponent.of(thing) != null


## Whether it still stands there, closed.
func _bars_the_way(barrier: Node2D) -> bool:
	if not is_instance_valid(barrier) or not barrier.is_inside_tree():
		return false
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = barrier.global_position
	query.collision_mask = Layers.bit(Layers.Category.SOLID, LevelBody.level_of(body))
	for hit: Dictionary in body.get_world_2d().direct_space_state.intersect_point(query):
		if hit["collider"] == barrier:
			return true
	return false


## What it runs into on the way to its prey, if that can be broken.
func _door_ahead() -> Node2D:
	if not body.mover.moving:
		return null
	var from: Vector2 = body.global_position
	var ahead: Vector2 = Vector2.from_angle(body.global_rotation)
	var hit: Dictionary = _solid_between(
		from, from + ahead * Units.m(body.def.attack_range_m) * 0.7
	)
	if hit.is_empty() or not _is_breakable(hit["collider"] as Node):
		return null
	_barrier_normal = hit["normal"]
	return hit["collider"] as Node2D


func _is_bedtime() -> bool:
	return body.system.sunlight > tuning.number("dormant.sleep_sunlight")


func _random(from: float, to: float) -> float:
	return Rng.stream(&"infected").randf_range(from, to)
