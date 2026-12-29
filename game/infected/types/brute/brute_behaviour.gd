extends InfectedTypeBehaviour
## An armoured mass that charges in a straight line. Doors, barricades and weak walls in the way
## give in, but a solid wall or a car stuns it, and then every blow counts double. So bait it into
## a wall, or burn it: its plates do not stop fire.

const SHAKE: float = 0.6
const SHAKE_SECONDS: float = 0.25
## How far to each side of its middle it feels for obstacles, as a share of its radius.
const SHOULDER: float = 0.75
const FEELER: float = 8.0

var _from: Vector2 = Vector2.ZERO


func setup(infected: Infected) -> void:
	super(infected)
	HealthComponent.of(body).modifiers.append(_take_hit)
	var agent: NavigationAgent2D = body.get_node("Agent")
	agent.max_speed = maxf(agent.max_speed, Units.m(body.def.param("charge_speed_mps")))


func wants_special(target: Node2D) -> bool:
	if not body.perception.sees_target:
		var reach_m: float = body.def.param("smash_reach_m")
		return barrier_towards(body.perception.last_known, reach_m) != null
	var distance: float = _distance_m(target)
	var is_far_enough: bool = distance >= body.def.param("charge_nearest_m")
	return is_far_enough and distance <= body.def.param("charge_reach_m")


func _special_begins() -> void:
	_from = body.global_position
	# An agent that never had a goal reports no velocity, and then the body would stand still.
	var ahead: Vector2 = Vector2.from_angle(body.global_rotation)
	(body.get_node("Agent") as NavigationAgent2D).target_position = _from + ahead * Units.PER_METRE
	# Ends even when something soft holds it up.
	_timer = body.def.param("charge_limit_s")
	_strike_with(
		body.def.param("charge_damage"),
		DamageInfo.BLUNT,
		body.def.param("charge_knockback_m"),
		body.def.param("charge_stagger")
	)


func _special_runs(delta: float) -> bool:
	var speed_mps: float = body.def.param("charge_speed_mps") * body.speed_scale()
	var obstacle: Node = _obstacle_ahead(Units.m(speed_mps) * delta)
	if obstacle != null:
		_run_into(obstacle)
		return false
	var run_m: float = Units.to_metres(body.global_position.distance_to(_from))
	if _timer <= 0.0 or run_m >= body.def.param("charge_distance_m"):
		return false
	body.mover.lunge(speed_mps)
	return true


## What it is about to hit with its middle or a shoulder.
func _obstacle_ahead(step: float) -> Node:
	var ahead: Vector2 = Vector2.from_angle(body.global_rotation)
	var radius: float = Units.m(body.def.radius_m)
	var level: Layers.Level = LevelBody.level_of(body)
	var mask: int = Layers.mask([Layers.Category.SOLID, Layers.Category.LOW], level)
	for side: float in [0.0, -SHOULDER, SHOULDER]:
		var from: Vector2 = body.global_position + ahead.orthogonal() * side * radius
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			from, from + ahead * (radius + step + FEELER), mask
		)
		var hit: Dictionary = body.get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			return hit["collider"] as Node
	return null


func _run_into(obstacle: Node) -> void:
	body.velocity = Vector2.ZERO
	NoiseEmitter.of(body).emit_noise(&"noise.infected.smash")
	Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS)
	var ahead: Vector2 = Vector2.from_angle(body.global_rotation)
	var level: Layers.Level = LevelBody.level_of(body)
	var place: Vector2 = body.global_position + ahead * Units.m(body.def.radius_m)
	Events.fx.effect_requested.emit(&"fx.debris", place, level, {"direction": -ahead})
	var health: HealthComponent = HealthComponent.of(obstacle)
	if health == null:
		CombatBody.of(body).stagger(body.def.param("stun_seconds"))
		return
	var info: DamageInfo = DamageInfo.create(
		body.def.param("structure_damage"), DamageInfo.BLUNT, body, body.def.team
	)
	info.level = level
	info.direction = ahead
	health.apply_damage(info)


## After its armour: stunned it lies open, and fire gets between the plates.
func _take_hit(info: DamageInfo) -> void:
	# Loading a save can give the body a new behaviour, and the old one must not count as well.
	if body.behaviour != self:
		return
	if body.state == Infected.State.STAGGER:
		info.amount *= body.def.param("stunned_factor")
	if info.type == DamageInfo.FIRE:
		info.amount *= body.def.param("fire_factor")
