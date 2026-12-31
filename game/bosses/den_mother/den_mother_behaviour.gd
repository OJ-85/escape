class_name DenMotherBehaviour
extends InfectedTypeBehaviour
## The Den Mother barely sees, and hunts what she hears. In the dark her hide turns almost every
## blow. Lamplight softens it and dazes her, and then she goes for the breaker that feeds it. She
## charges in a straight line, and as she weakens she calls a brood out of the growths that are
## still uncut. For the last third she tears out the wiring. Then only a charge into a wall opens
## her, so her prey has to call her. See docs/features/den_mother.md.

## How far ahead of her skin she feels for walls while she charges, in world units.
const FEELER: float = 8.0
const SHAKE: float = 0.5
const SHAKE_SECONDS: float = 0.25
const BROOD: StringName = &"enemy.den_brood"
## In these states she can turn to a breaker.
const FREE: Array[Infected.State] = [
	Infected.State.IDLE, Infected.State.INVESTIGATE, Infected.State.CHASE
]

## The breaker she is after, or null.
var _box: DenBreaker = null
var _until_daze: float = 0.0
var _from: Vector2 = Vector2.ZERO
var _is_dark: bool = false
## Seconds for which a wall has left her soft.
var _split_seconds: float = 0.0


func setup(infected: Infected) -> void:
	super(infected)
	var health: HealthComponent = HealthComponent.of(body)
	health.modifiers.append(_take_hit)
	health.damaged.connect(_on_hurt)
	var agent: NavigationAgent2D = body.get_node("Agent")
	agent.max_speed = maxf(agent.max_speed, Units.m(body.def.param("charge_speed_mps")))
	ChargeMark.put_on(body)


func is_in_light() -> bool:
	return light_on_her() != &""


## Whether a blow gets through her hide now.
func is_soft() -> bool:
	return is_in_light() or _split_seconds > 0.0


## The last third, after she has torn out the wiring.
func is_dark() -> bool:
	return _is_dark


## Dazed, or getting up from a blow or a charge.
func is_open() -> bool:
	var is_spent: bool = body.state == Infected.State.ATTACK and _phase == AttackPhase.RECOVER
	return body.state == Infected.State.STAGGER or is_spent


## The circuit whose lamps shine on her, or empty.
func light_on_her() -> StringName:
	var den: DenSystem = DenSystem.current(body.get_tree())
	return den.lit_by(body.global_position) if den != null and den.is_open() else &""


func act(delta: float) -> void:
	super(delta)
	_split_seconds = maxf(_split_seconds - delta, 0.0)
	var health: HealthComponent = HealthComponent.of(body)
	var is_low: bool = health.health <= health.max_health * body.def.param("dark_below")
	if is_low and not _is_dark and body.state in FREE:
		_tear_out_the_wiring()


func think(delta: float) -> void:
	_until_daze -= delta
	if body.state == Infected.State.DORMANT and is_in_light():
		body.play(body.def.sound_notice)
		body.set_state(Infected.State.IDLE)
	if body.state != Infected.State.DORMANT and body.state != Infected.State.STAGGER:
		_mind_the_light()
	if _box != null and body.state in FREE:
		_go_for_the_box()
		return
	super(delta)


## Whoever makes a noise near her is prey, so walking around her in the dark is no way out.
func hear(noise: NoiseEvent, loudness: float) -> void:
	var source: Node2D = noise.source as Node2D if is_instance_valid(noise.source) else null
	var is_awake: bool = body.state != Infected.State.DORMANT
	if source == null or not source.is_in_group(Groups.PLAYER) or not is_awake:
		super(noise, loudness)
		return
	body.perception.alert_to(source)
	body.perception.last_known = noise.position
	if body.state == Infected.State.IDLE or body.state == Infected.State.INVESTIGATE:
		body.play(body.def.sound_notice)
		body.set_state(Infected.State.CHASE)


func attack_animation() -> StringName:
	if is_special():
		return &"charge_ready"
	if is_instance_valid(_box) and _obstacle == _box:
		return &"smash_breaker"
	return super()


func wants_special(target: Node2D) -> bool:
	var distance: float = _distance_m(target)
	if distance < body.def.param("charge_nearest_m") or distance > body.def.param("charge_reach_m"):
		return false
	var level: Layers.Level = LevelBody.level_of(body)
	return SightQuery.is_clear(body, body.global_position, target.global_position, level)


# --- The light


func _mind_the_light() -> void:
	var den: DenSystem = DenSystem.current(body.get_tree())
	if _box != null and (not is_instance_valid(_box) or not den.power.is_live(_box.circuit)):
		_box = null
	if _box != null or den == null:
		return
	var circuit: StringName = light_on_her()
	if circuit == &"" or den.state_of(den.def.id).is_cleared:
		return
	_box = DenBreaker.of_circuit(body.get_tree(), circuit)
	if _until_daze <= 0.0:
		_until_daze = body.def.param("daze_rest_s")
		cry("daze")
		CombatBody.of(body).stagger(body.def.param("daze_s"))


func _go_for_the_box() -> void:
	var near: Node2D = body.perception.valid_target()
	if _distance_m(_box) <= body.def.param("smash_reach_m"):
		_obstacle = _box
		body.set_state(Infected.State.ATTACK)
	elif near != null and can_attack(near):
		body.set_state(Infected.State.ATTACK)
	else:
		body.mover.go_to(_box.global_position, body.def.param("to_breaker_mps"))


func _act_attack(delta: float) -> void:
	var was_winding_up: bool = _phase == AttackPhase.WINDUP
	super(delta)
	var strikes: bool = was_winding_up and _phase == AttackPhase.ACTIVE and not is_special()
	if strikes and _box != null and _obstacle == _box:
		_box.smash()
		_box = null
		Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS)


func _tear_out_the_wiring() -> void:
	_is_dark = true
	if body.rig() != null:
		body.rig().play(&"tear_wiring")
	_box = null
	cry("daze")
	Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS * 2.0)
	for node: Node in body.get_tree().get_nodes_in_group(DenBreaker.GROUP):
		(node as DenBreaker).smash()
	DenSystem.current(body.get_tree()).power.cut_off()


# --- The charge


func _special_begins() -> void:
	var look := body.rig() as DenMotherRig
	if look != null:
		look.charge()
	_from = body.global_position
	# An agent that never had a goal reports no velocity, and then the body would stand still.
	var ahead: Vector2 = Vector2.from_angle(body.global_rotation)
	(body.get_node("Agent") as NavigationAgent2D).target_position = _from + ahead * Units.PER_METRE
	_timer = body.def.param("charge_limit_s")
	_strike_with(
		body.def.param("charge_damage"),
		DamageInfo.BLUNT,
		body.def.param("charge_knockback_m"),
		body.def.param("charge_stagger")
	)


func _special_runs(delta: float) -> bool:
	var speed_mps: float = body.def.param("charge_speed_mps") * body.speed_scale()
	if _is_wall_ahead(Units.m(speed_mps) * delta):
		body.velocity = Vector2.ZERO
		NoiseEmitter.of(body).emit_noise(&"noise.den_mother.crash")
		Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS)
		# Back the way she came, or she stays wedged between a wall and what stands beside it.
		var back: Vector2 = -Vector2.from_angle(body.global_rotation)
		CombatBody.of(body).push(back, body.def.param("rebound_m"))
		if _is_dark:
			_split_seconds = body.def.param("split_s")
			CombatBody.of(body).stagger(_split_seconds)
		var look := body.rig() as DenMotherRig
		if look != null:
			look.wall_impact(_is_dark)
		return false
	var run_m: float = Units.to_metres(body.global_position.distance_to(_from))
	if _timer <= 0.0 or run_m >= body.def.param("charge_distance_m"):
		return false
	body.mover.lunge(speed_mps)
	return true


## In the dark she has nothing else to do, and her prey nothing else to strike at.
func _special_ends() -> void:
	if _is_dark:
		_rest = body.def.param("dark_rest_s")


func _is_wall_ahead(step: float) -> bool:
	var from: Vector2 = body.global_position
	var reach: float = Units.m(body.def.radius_m) + step + FEELER
	var mask: int = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW], LevelBody.level_of(body)
	)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, from + Vector2.from_angle(body.global_rotation) * reach, mask
	)
	return not body.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


# --- Her hide and her brood


func _take_hit(info: DamageInfo) -> void:
	# Loading a save gives the body a new behaviour, and the old one must not count as well.
	if body.behaviour != self or info.type == DamageInfo.FALL:
		return
	if not is_soft():
		info.amount *= body.def.param("dark_factor")
		return
	info.amount *= body.def.param("lit_factor" if is_in_light() else "split_factor")
	if info.type == DamageInfo.SLASH:
		# Soft, she can be cut, which her armour otherwise prevents.
		info.amount *= body.def.param("lit_slash_factor")


func _on_hurt(info: DamageInfo) -> void:
	var health: HealthComponent = HealthComponent.of(body)
	if body.behaviour != self or health.is_dead():
		return
	var before: float = (health.health + info.amount) / health.max_health
	var calls: int = calls_between(
		before, health.health / health.max_health, body.def.param("brood_calls") as int
	)
	if calls > 0:
		_call_brood.call_deferred()


## How many of the evenly spread marks a fall in health goes past.
static func calls_between(before: float, after: float, marks: int) -> int:
	var passed: int = 0
	for mark: int in range(1, marks + 1):
		var at: float = mark / (marks + 1.0)
		if before > at and after <= at:
			passed += 1
	return passed


func _call_brood() -> void:
	if not body.is_inside_tree() or body.state == Infected.State.DEAD:
		return
	cry("brood")
	var look := body.rig() as DenMotherRig
	if look != null:
		look.call_brood()
	var room: int = body.def.param("brood_limit") as int - _brood_size()
	var level: Layers.Level = LevelBody.level_of(body)
	for nest: DenGrowth in _nests():
		if room <= 0:
			return
		room -= 1
		var at: Vector2 = nest.global_position
		var child: Infected = body.system.spawn(BROOD, at, level)
		Events.fx.effect_requested.emit(&"fx.dust", at, level, {})
		var prey: Node2D = body.perception.valid_target()
		if prey != null:
			child.perception.alert_to(prey)
			child.set_state(Infected.State.CHASE)


func _nests() -> Array[DenGrowth]:
	var result: Array[DenGrowth] = []
	for node: Node in body.get_tree().get_nodes_in_group(DenGrowth.GROUP):
		var growth: DenGrowth = node as DenGrowth
		if not growth.is_cut and not growth.is_heart:
			result.append(growth)
	return result


func _brood_size() -> int:
	return (
		body
		. get_tree()
		. get_nodes_in_group(Groups.INFECTED)
		. filter(
			func(node: Node) -> bool: return node is Infected and (node as Infected).def_id == BROOD
		)
		. size()
	)
