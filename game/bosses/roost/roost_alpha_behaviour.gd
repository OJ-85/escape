class_name RoostAlphaBehaviour
extends InfectedTypeBehaviour
## The alpha of the Roost. It circles its prey in the dark and pounces from far off. Old burns
## taught it to bear ultraviolet light for a moment, so unlike its pack it comes into it, but
## there it burns, falls and lies open. As it weakens it howls its young out of the nests, and
## below half its health it pounces twice. See docs/features/roost.md.

const YOUNG: StringName = &"enemy.roost_young"
const SHAKE: float = 0.55
const SHAKE_SECONDS: float = 0.25

var _until_daze: float = 0.0
## How long it has wanted to get closer and could not.
var _held_up_seconds: float = 0.0
var _is_flying: bool = false
var _flight: float = 0.0
var _flight_seconds: float = 0.0
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _is_second: bool = false
var _side: float = 1.0
var _mark: RoostMark = null


func setup(infected: Infected) -> void:
	super(infected)
	var health: HealthComponent = HealthComponent.of(body)
	health.modifiers.append(_take_hit)
	health.damaged.connect(_on_hurt)


func is_in_light() -> bool:
	return _burns(body.global_position)


## In the light, or down from it.
func is_open() -> bool:
	return is_in_light() or body.state == Infected.State.STAGGER


func is_flying() -> bool:
	return _is_flying


func is_in_the_way() -> bool:
	return not is_flying()


## Where its pounce comes down. Only means something while it is special.
func landing() -> Vector2:
	return _to


func think(delta: float) -> void:
	_until_daze -= delta
	var is_still: bool = body.state == Infected.State.CHASE and body.velocity.is_zero_approx()
	_held_up_seconds = _held_up_seconds + delta if is_still else 0.0
	if _is_flying:
		return
	if body.state == Infected.State.DORMANT:
		_sleep_lightly()
	elif body.state != Infected.State.STAGGER and body.state != Infected.State.DEAD:
		if _until_daze <= 0.0 and is_in_light():
			_burn()
	super(delta)


func enter(state: Infected.State) -> void:
	super(state)
	if state != Infected.State.ATTACK:
		_is_flying = false
		_drop_mark()


func wants_special(target: Node2D) -> bool:
	var distance: float = _distance_m(target)
	if LevelBody.level_of(target) != LevelBody.level_of(body):
		return false
	# Something it cannot walk past, such as a wreck, does not keep it from leaping.
	var is_held_up: bool = _held_up_seconds >= body.def.param("held_up_s")
	return (
		(distance >= body.def.param("pounce_nearest_m") or is_held_up)
		and distance <= body.def.param("pounce_reach_m")
		and body.perception.sees_target
	)


## Between two pounces it keeps its distance and circles, away from any light.
func _think_chase(delta: float) -> void:
	var sense: InfectedPerception = body.perception
	var target: Node2D = sense.valid_target()
	var must_wait: bool = target != null and sense.sees_target and _rest > 0.0
	if not must_wait or can_attack(target):
		super(delta)
		return
	sense.look(delta)
	var around: Vector2 = target.global_position
	var angle: float = around.angle_to_point(body.global_position)
	for turn: float in [0.8 * _side, -0.8 * _side, 0.0]:
		var spot: Vector2 = (
			around + Vector2.from_angle(angle + turn) * Units.m(body.def.param("circle_m"))
		)
		if _can_land(spot) and not _burns(spot):
			if turn * _side < 0.0:
				_side = -_side
			body.mover.go_to(spot, chase_speed())
			return
	_side = -_side
	body.mover.go_to(around, chase_speed(), body.def.attack_range_m * 0.8)


## It sleeps until something is loud, or comes too near.
func _sleep_lightly() -> void:
	for target: Node2D in body.system.targets():
		if LevelBody.level_of(target) != LevelBody.level_of(body):
			continue
		if _distance_m(target) <= body.def.param("wakes_at_m"):
			body.perception.alert_to(target)
			body.play(body.def.sound_notice)
			body.set_state(Infected.State.CHASE)
			return


# --- The pounce


func start_special() -> void:
	super()
	var health: HealthComponent = HealthComponent.of(body)
	if _is_second:
		_timer = body.def.param("second_windup_s")
		body.show_swing()
	_is_second = not _is_second and health.health < health.max_health * 0.5
	_to = _aim()
	_mark = RoostMark.new()
	_mark.radius = Units.m(body.def.param("land_radius_m"))
	WorldRoot.current(body.get_tree()).spawn(_mark, _to, LevelBody.level_of(body))


## The mark follows the prey until it leaps. From then on the place is fixed.
func _act_attack(delta: float) -> void:
	if _special and _phase == AttackPhase.WINDUP:
		_to = _aim()
		if is_instance_valid(_mark):
			_mark.global_position = _to
	super(delta)


func _aim() -> Vector2:
	var target: Node2D = body.perception.valid_target()
	if target == null:
		return body.global_position
	var at: Vector2 = target.global_position
	# It leaps at where running prey is going, so that running straight on is no way out.
	var runner: CharacterBody2D = target as CharacterBody2D
	if runner == null:
		return at
	var metres: float = Units.to_metres(body.global_position.distance_to(at))
	var ahead: Vector2 = at + runner.velocity * _flight_time(metres) * body.def.param("lead")
	return ahead if _can_land(ahead) else at


func _flight_time(metres: float) -> float:
	return maxf(metres / body.def.param("flight_mps"), body.def.param("flight_seconds_min"))


func _special_begins() -> void:
	_from = body.global_position
	_is_flying = true
	_flight = 0.0
	_flight_seconds = _flight_time(Units.to_metres(_from.distance_to(_to)))
	if not _from.is_equal_approx(_to):
		body.global_rotation = _from.angle_to_point(_to)
	if is_instance_valid(_mark):
		_mark.is_set = true


## Through the air nothing stops it, and nothing hits it.
func _special_runs(delta: float) -> bool:
	_flight = minf(_flight + delta, _flight_seconds)
	body.velocity = Vector2.ZERO
	body.global_position = _from.lerp(_to, _flight / _flight_seconds)
	if _flight < _flight_seconds:
		return true
	_land()
	return false


func _land() -> void:
	_is_flying = false
	var level: Layers.Level = LevelBody.level_of(body)
	cry("land")
	Events.fx.effect_requested.emit(&"fx.dust", _to, level, {})
	Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS)
	NoiseEmitter.of(body).emit_noise(&"noise.roost.land")
	for target: Node2D in body.system.targets():
		if LevelBody.level_of(target) != level:
			continue
		if _distance_m(target) <= body.def.param("land_radius_m"):
			_crush(target)
	if is_in_light():
		_burn()


func _crush(target: Node2D) -> void:
	var box: Hurtbox = target.get_node_or_null(^"Hurtbox") as Hurtbox
	if box == null:
		return
	var info: DamageInfo = DamageInfo.create(
		body.def.param("land_damage"), DamageInfo.SLASH, body, body.def.team
	)
	info.amount *= CombatBody.of(body).damage_multiplier()
	info.level = LevelBody.level_of(body)
	info.position = target.global_position
	info.direction = _from.direction_to(_to)
	info.knockback = body.def.param("land_knockback_m")
	info.stagger = body.def.param("land_stagger")
	info.meta[&"enemy"] = body.def.id
	box.receive(info)


func _special_ends() -> void:
	_is_flying = false
	_drop_mark()
	if _is_second:
		_rest = body.def.param("second_after_s")


func _drop_mark() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
	_mark = null


func _can_land(spot: Vector2) -> bool:
	var probe: TraversalProbe = TraversalProbe.new(body, Units.m(body.def.radius_m))
	return probe.can_stand(spot, LevelBody.level_of(body))


# --- Light


func _burns(at: Vector2) -> bool:
	var senses: SensesSystem = SensesSystem.current(body.get_tree())
	var level: Layers.Level = LevelBody.level_of(body)
	return senses != null and senses.light_at(at, level).y >= body.def.param("uv_hurts")


func _burn() -> void:
	_is_second = false
	_until_daze = body.def.param("daze_s") + body.def.param("daze_rest_s")
	cry("daze")
	CombatBody.of(body).stagger(body.def.param("daze_s"))
	# Its weight tears the lamp's cable, so no light holds it for ever.
	RoostLight.trip_at(body.get_tree(), body.global_position, body.def.param("daze_s"))


# --- Its hide and its young


func _take_hit(info: DamageInfo) -> void:
	# Loading a save gives the body a new behaviour, and the old one must not count as well.
	if body.behaviour != self or info.type == DamageInfo.FALL:
		return
	if _is_flying:
		info.amount = 0.0
	else:
		info.amount *= body.def.param("open_factor" if is_open() else "hide_factor")


func _on_hurt(info: DamageInfo) -> void:
	var health: HealthComponent = HealthComponent.of(body)
	if body.behaviour != self or health.is_dead():
		return
	var before: float = (health.health + info.amount) / health.max_health
	var marks: int = body.def.param("howls") as int
	if howls_between(before, health.health / health.max_health, marks) > 0:
		_howl.call_deferred()


## How many of the evenly spread marks a fall in health goes past.
static func howls_between(before: float, after: float, marks: int) -> int:
	var passed: int = 0
	for mark: int in range(1, marks + 1):
		var at: float = mark / (marks + 1.0)
		if before > at and after <= at:
			passed += 1
	return passed


func _howl() -> void:
	if not body.is_inside_tree() or body.state == Infected.State.DEAD:
		return
	cry("howl")
	for child: Node in body.get_children():
		if child is ArtRig:
			(child as ArtRig).play(&"cry")
	var room: int = body.def.param("young_limit") as int - young_in(body.get_tree()).size()
	for node: Node in body.get_tree().get_nodes_in_group(RoostNest.GROUP):
		if room <= 0:
			return
		var nest: RoostNest = node as RoostNest
		if nest.is_torn:
			continue
		room -= 1
		var level: Layers.Level = LevelBody.level_of(body)
		var child: Infected = body.system.spawn(YOUNG, nest.global_position, level)
		Events.fx.effect_requested.emit(&"fx.dust", nest.global_position, level, {})
		var prey: Node2D = body.perception.valid_target()
		if prey != null:
			child.perception.alert_to(prey)
			child.set_state(Infected.State.CHASE)


static func young_in(tree: SceneTree) -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in tree.get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and infected.def_id == YOUNG:
			result.append(infected)
	return result
