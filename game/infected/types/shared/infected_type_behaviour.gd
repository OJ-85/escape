class_name InfectedTypeBehaviour
extends InfectedBehaviour
## Base of the types with a second, special attack beside the plain strike, such as a scream or
## a charge. The special has the same three phases as the strike, and a stagger interrupts it.
##
## Its times are the `params` special_windup_s, special_recover_s and special_rest_s. Every type
## also calls now and then, so it can be told by ear before it is seen.

var _special: bool = false
## Seconds until the next special.
var _rest: float = 0.0
var _until_call: float = 0.0


func setup(infected: Infected) -> void:
	super(infected)
	_until_call = _call_pause()
	if NoiseEmitter.of(body) == null:
		var emitter: NoiseEmitter = NoiseEmitter.new()
		emitter.name = "NoiseEmitter"
		body.add_child(emitter)


## Whether to start the special on a target it hunts. Asked only while it is rested.
func wants_special(_target: Node2D) -> bool:
	return false


func start_special() -> void:
	_special = true
	body.set_state(Infected.State.ATTACK)


func is_special() -> bool:
	return _special


func seconds_after_blow() -> float:
	return 0.0 if _special else super()


func attack_animation() -> StringName:
	var has_own: bool = body.rig() != null and body.rig().has_animation(&"special")
	return &"special" if _special and has_own else super()


## How far the wind-up of the special is, from 0 to 1. Is 0 at all other times.
func special_share() -> float:
	if not _special or _phase != AttackPhase.WINDUP or body.state != Infected.State.ATTACK:
		return 0.0
	return clampf(1.0 - _timer / body.def.param("special_windup_s"), 0.0, 1.0)


## Whether the special itself is under way, such as the run of a charge.
func is_special_running() -> bool:
	return _special and _phase == AttackPhase.ACTIVE and body.state == Infected.State.ATTACK


## Whether it no longer turns with its prey, for the last moment of a wind-up. The optional param
## `special_aim_fixed_s` says how long that is.
func is_aim_fixed() -> bool:
	return _timer <= (body.def.params.get("special_aim_fixed_s", 0.0) as float)


## Plays a sound of this type, such as `sfx.infected.brute_roar`.
func cry(what: String) -> void:
	var type: String = String(body.def.id).get_slice(".", 1)
	body.play(StringName("sfx.infected.%s_%s" % [type, what]))


func enter(state: Infected.State) -> void:
	if state == Infected.State.ATTACK and _special:
		state_seconds = 0.0
		body.mover.stop()
		_phase = AttackPhase.WINDUP
		_timer = body.def.param("special_windup_s")
		cry("special")
		Events.combat.attack_started.emit(body, body.def.id)
		return
	if _special:
		_special = false
		_obstacle = null
		_rest = body.def.param("special_rest_s")
		_special_ends()
	super(state)


func act(delta: float) -> void:
	super(delta)
	_rest = maxf(_rest - delta, 0.0)
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = _call_pause()
		var is_calm: bool = body.state in [Infected.State.IDLE, Infected.State.DORMANT]
		if is_calm and body.detail == InfectedSystem.Detail.FULL:
			cry("call")


func _think_chase(delta: float) -> void:
	var target: Node2D = body.perception.valid_target()
	if target != null and _rest <= 0.0 and wants_special(target):
		start_special()
	else:
		super(delta)


func _act_attack(delta: float) -> void:
	if not _special:
		super(delta)
		return
	_timer -= delta
	match _phase:
		AttackPhase.WINDUP:
			var target: Node2D = body.perception.valid_target()
			if is_instance_valid(_obstacle):
				target = _obstacle
			if target != null and not is_aim_fixed():
				body.mover.face(target.global_position)
			if _timer <= 0.0:
				_phase = AttackPhase.ACTIVE
				_special_begins()
		AttackPhase.ACTIVE:
			if not _special_runs(delta) and body.state == Infected.State.ATTACK:
				_phase = AttackPhase.RECOVER
				_timer = body.def.param("special_recover_s")
				if body.rig() != null:
					body.rig().finish_swing(_timer)
				body.end_strike()
				_special_ends()
		AttackPhase.RECOVER:
			if _timer <= 0.0:
				_obstacle = null
				resume_hunt()


## The end of the wind-up.
func _special_begins() -> void:
	pass


## Called on every step from then on, until it returns false.
func _special_runs(_delta: float) -> bool:
	return false


## Undoes what lasts. Called at the end and when it is interrupted, so maybe twice.
func _special_ends() -> void:
	pass


## A strike with other numbers than those of the definition.
func _strike_with(
	amount: float, type: StringName, knockback_m: float, stagger_points: float
) -> void:
	var info: DamageInfo = DamageInfo.create(amount, type, body, body.def.team)
	info.amount *= CombatBody.of(body).damage_multiplier()
	info.direction = Vector2.from_angle(body.global_rotation)
	info.knockback = knockback_m
	info.stagger = stagger_points
	info.meta[&"enemy"] = body.def.id
	(body.get_node("Hitbox") as Hitbox).activate(info)


func _distance_m(target: Node2D) -> float:
	return Units.to_metres(body.global_position.distance_to(target.global_position))


## What bars the straight way to a place, if it has health and so can be broken: a door, a
## barricade. Null for plain walls and when it is further away than the reach.
func barrier_towards(point: Vector2, reach_m: float) -> Node2D:
	var from: Vector2 = body.global_position
	var way: Vector2 = (point - from).limit_length(Units.m(reach_m))
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, from + way, Layers.bit(Layers.Category.SOLID, LevelBody.level_of(body))
	)
	var hit: Dictionary = body.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or HealthComponent.of(hit["collider"] as Node) == null:
		return null
	return Components.entity_of(hit["collider"] as Node) as Node2D


## Looks and sounds only, so it does not touch the seeded streams.
func _call_pause() -> float:
	return randf_range(body.def.param("call_min_s"), body.def.param("call_max_s"))
