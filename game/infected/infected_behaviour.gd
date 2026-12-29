class_name InfectedBehaviour
extends RefCounted
## Decides what one infected does. A type that needs more than numbers extends this script,
## overrides what differs, and names itself in its definition's `behaviour` field.
##
## `think` runs a few times a second and makes decisions. `act` runs on every movement step
## and only does what must be smooth.

enum AttackPhase { WINDUP, ACTIVE, RECOVER }

var body: Infected = null
var tuning: TuningTable = Content.tuning(&"infected")
## Seconds in the current state.
var state_seconds: float = 0.0

var _timer: float = 0.0
var _looking: bool = false
## A closed door it is beating on, or null.
var _obstacle: Node2D = null
var _phase: AttackPhase = AttackPhase.WINDUP
## How much longer hits can still hold up the blow under way.
var _delay_left: float = 0.0


func setup(infected: Infected) -> void:
	body = infected


## Whether the player runs into it. Not while it is in the air.
func is_in_the_way() -> bool:
	return true


## Until the blow it is winding up lands, or INF when none is under way.
func seconds_to_blow() -> float:
	var winds_up: bool = body.state == Infected.State.ATTACK and _phase == AttackPhase.WINDUP
	return _timer if winds_up else INF


## Speed of the chase in metres per second. Called often.
func chase_speed() -> float:
	return body.def.chase_speed_mps


## Whether to start an attack on a target it sees.
func can_attack(target: Node2D) -> bool:
	var offset: Vector2 = target.global_position - body.global_position
	if offset.length() > Units.m(body.def.attack_range_m):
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
		Infected.State.CHASE:
			if not body.perception.sees_target:
				body.perception.last_known = noise.position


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
	var target: Node2D = sense.valid_target()
	if target == null:
		sense.forget()
		body.set_state(Infected.State.IDLE)
		return
	if not sense.sees_target:
		_obstacle = _door_ahead()
		if _obstacle != null:
			body.set_state(Infected.State.ATTACK)
			return
		var searched: bool = (
			not body.mover.moving and sense.unseen_seconds > tuning.number("sense.track_seconds")
		)
		if searched or sense.unseen_seconds > body.def.memory_seconds:
			sense.awareness = 0.0
			investigate(sense.last_known)
			return
	elif can_attack(target):
		body.set_state(Infected.State.ATTACK)
		return
	var close: float = body.def.attack_range_m * tuning.number("move.stop_share")
	var distance: float = body.global_position.distance_to(sense.last_known)
	if sense.sees_target and distance <= Units.m(close):
		# Near enough, so all that is left is to turn to it.
		body.mover.stop()
		body.mover.face(sense.last_known)
	else:
		body.mover.go_to(sense.last_known, chase_speed(), close if sense.sees_target else -1.0)


func _act_attack(delta: float) -> void:
	_timer -= delta
	var target: Node2D = body.perception.valid_target()
	if is_instance_valid(_obstacle):
		target = _obstacle
	if _phase == AttackPhase.WINDUP and target != null:
		body.mover.face(target.global_position)
	if _timer > 0.0:
		return
	match _phase:
		AttackPhase.WINDUP:
			_phase = AttackPhase.ACTIVE
			_timer = body.def.attack_active_s
			body.strike()
			body.mover.lunge(body.def.attack_lunge_mps)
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


## What it runs into on the way to its prey, if that can be broken.
func _door_ahead() -> Node2D:
	if not body.mover.moving:
		return null
	var from: Vector2 = body.global_position
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from,
		from + Vector2.from_angle(body.global_rotation) * Units.m(body.def.attack_range_m) * 0.7,
		Layers.bit(Layers.Category.SOLID, LevelBody.level_of(body))
	)
	var hit: Dictionary = body.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or HealthComponent.of(hit["collider"] as Node) == null:
		return null
	return hit["collider"] as Node2D


func _is_bedtime() -> bool:
	return body.system.sunlight > tuning.number("dormant.sleep_sunlight")


func _random(from: float, to: float) -> float:
	return Rng.stream(&"infected").randf_range(from, to)
