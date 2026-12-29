class_name NightjarBehaviour
extends InfectedBehaviour
## The apex hunter of the night. It climbs any wall, leaps between roofs and hunts in a pack
## that circles its prey. Ultraviolet light is the one thing it does not face. Alone it does not
## stand and trade blows: once hit it slips away into the dark and comes back from another side.

var pack: NightjarPack = null

var _link: NightjarClimbMap.Link = null
var _leap_from: Vector2 = Vector2.INF
var _leap_to: Vector2 = Vector2.INF
var _leap_seconds: float = 0.0
var _leap_length: float = 0.0
var _has_settled: bool = false
## Circles until then instead of striking.
var _strikes_after: float = 0.0
var _was_hit: bool = false
var _slips_until: float = -INF
var _slip_to: Vector2 = Vector2.ZERO


func setup(infected: Infected) -> void:
	super(infected)
	var health: HealthComponent = HealthComponent.of(body)
	# Before the body's own, which turns the blow into stagger and broken limbs.
	health.modifiers.push_front(_shrug_off)
	health.damaged.connect(_on_hit)


func is_leaping() -> bool:
	return _leap_to != Vector2.INF


func is_in_the_way() -> bool:
	return not is_leaping()


func enter(state: Infected.State) -> void:
	super(state)
	if state == Infected.State.ATTACK:
		var wait: float = body.def.param("circle_seconds")
		_strikes_after = NightjarPack.now() + _random(wait * 0.5, wait * 1.5)


func act(delta: float) -> void:
	if is_leaping():
		_leap(delta)
	else:
		super(delta)


func think(delta: float) -> void:
	if is_leaping():
		return
	if not _has_settled:
		_settle()
	if pack == null:
		pack = NightjarPack.join(body)
	if body.state in [Infected.State.ATTACK, Infected.State.STAGGER, Infected.State.DEAD]:
		return
	_watch(delta)
	_check_light()
	if pack.is_afraid():
		_flee()
	elif pack.prey() != null and _is_slipping(pack.prey()):
		body.mover.go_to(_slip_to, body.def.param("slip_mps"))
	elif pack.prey() != null:
		if body.state != Infected.State.CHASE:
			body.perception.alert_to(pack.prey())
			body.set_state(Infected.State.CHASE)
		_hunt()
	else:
		super(delta)


## Its hide turns a light blow, unless ultraviolet light has softened it. Nothing stops a leap at
## the prey, and only a shove stops it from crouching for one or slipping away.
func _shrug_off(info: DamageInfo) -> void:
	if not info.meta.has(CombatDamage.META_MOVE):
		return
	var is_shove: bool = info.meta[CombatDamage.META_MOVE] == MeleeMoveset.SHOVE
	if body.state == Infected.State.ATTACK and _phase != AttackPhase.RECOVER:
		if _phase == AttackPhase.ACTIVE or not is_shove:
			info.stagger = 0.0
	if NightjarPack.now() < _slips_until and not is_shove:
		info.stagger = 0.0
	if _burns(body.global_position, LevelBody.level_of(body)):
		return
	var least: float = body.def.param("weak_blow_share")
	var weight: float = inverse_lerp(
		body.def.param("weak_blow"), body.def.param("strong_blow"), info.amount
	)
	info.amount *= lerpf(least, 1.0, clampf(weight, 0.0, 1.0))


func _on_hit(info: DamageInfo) -> void:
	_was_hit = _was_hit or (info.amount > 0.0 and info.meta.has(CombatDamage.META_MOVE))


func _is_slipping(prey: Node2D) -> bool:
	if _was_hit:
		_was_hit = false
		if pack.size() == 1:
			var time: float = body.def.param("slip_seconds")
			_slips_until = NightjarPack.now() + _random(time * 0.7, time * 1.3)
			_strikes_after = 0.0
			_slip_to = _darkest_side(prey.global_position)
	return NightjarPack.now() < _slips_until


## Of the places around the prey that it can run to, the one with the least light.
func _darkest_side(around: Vector2) -> Vector2:
	var level: Layers.Level = LevelBody.level_of(body)
	var senses: SensesSystem = SensesSystem.current(body.get_tree())
	var away: float = around.angle_to_point(body.global_position)
	var best: Vector2 = body.global_position
	var least: float = INF
	for turn: float in [-1.4, -0.7, 0.0, 0.7, 1.4]:
		var reach: float = Units.m(body.def.param("slip_m"))
		var place: Vector2 = around + Vector2.from_angle(away + turn) * reach
		if not SightQuery.is_clear(body, body.global_position, place, level):
			continue
		var light: float = senses.light_at(place, level).x if senses != null else 0.0
		# A little chance, so that it does not return from the same side every time.
		light += _random(0.0, 0.1)
		if light < least:
			least = light
			best = place
	return best


## Looks, and feels prey that is close on another level.
func _watch(delta: float) -> void:
	var sense: InfectedPerception = body.perception
	if pack.prey() != null or body.state == Infected.State.CHASE:
		sense.look(delta)
	var found: Node2D = null
	if sense.sees_target and sense.awareness >= 1.0:
		found = sense.valid_target()
	for candidate: Node2D in body.system.targets():
		var distance: float = body.global_position.distance_to(candidate.global_position)
		var is_felt: bool = distance <= Units.m(body.def.param("feel_m"))
		var is_above: bool = LevelBody.level_of(candidate) != LevelBody.level_of(body)
		if not is_felt or not body.system.may_target(body, candidate):
			continue
		# Prey on two levels would send it up and down for ever, so it stays with the one it
		# hunts for as long as that one is near.
		if candidate == pack.prey():
			found = candidate
			break
		if is_above:
			found = candidate
	if found != null and pack.spot(found) and not pack.is_afraid():
		body.play(body.def.sound_notice)


func _check_light() -> void:
	var level: Layers.Level = LevelBody.level_of(body)
	if _burns(body.global_position, level):
		pack.break_off(body.global_position)
		return
	var ahead: Vector2 = Vector2.from_angle(body.global_rotation) * Units.m(1.5)
	if body.mover.moving and not pack.is_afraid() and _burns(body.global_position + ahead, level):
		pack.break_off(body.global_position + ahead)
		return
	var prey: Node2D = pack.prey()
	if prey == null:
		return
	var near: float = Units.m(body.def.param("light_distance_m"))
	if body.global_position.distance_to(prey.global_position) > near:
		return
	if _burns(prey.global_position, LevelBody.level_of(prey)):
		pack.break_off(prey.global_position)


func _burns(at: Vector2, level: Layers.Level) -> bool:
	var senses: SensesSystem = SensesSystem.current(body.get_tree())
	return senses != null and senses.light_at(at, level).y >= body.def.param("uv_fear")


## Keeps its distance from the light and watches it.
func _flee() -> void:
	if body.state != Infected.State.INVESTIGATE:
		body.set_state(Infected.State.INVESTIGATE)
	var away: Vector2 = body.global_position - pack.danger
	if away.length() >= Units.m(body.def.param("flee_m")):
		body.mover.stop()
		body.mover.face(pack.danger)
		return
	if away.is_zero_approx():
		away = Vector2.from_angle(_random(0.0, TAU))
	var goal: Vector2 = pack.danger + away.normalized() * Units.m(body.def.param("flee_m") + 2.0)
	body.mover.go_to(goal, body.def.chase_speed_mps)


func _hunt() -> void:
	var prey: Node2D = pack.prey()
	var at: Vector2 = body.global_position
	var level: Layers.Level = LevelBody.level_of(body)
	var prey_level: Layers.Level = LevelBody.level_of(prey)
	var climbs: NightjarClimbMap = _climb_map()
	# The map knows whole cells only. Prey at arm's length needs no way round.
	var is_at_hand: bool = (
		level == prey_level
		and at.distance_to(prey.global_position) <= Units.m(body.def.attack_range_m)
	)
	if climbs != null and not is_at_hand:
		_link = climbs.next_link(at, level, prey.global_position, prey_level)
		if _link != null:
			_go_to_link(climbs)
			return
	var sees: bool = level == prey_level and body.perception.sees_target
	if not sees:
		_obstacle = _door_ahead()
		if _obstacle != null:
			body.set_state(Infected.State.ATTACK)
			return
		body.mover.go_to(prey.global_position, chase_speed())
		return
	var is_ready: bool = NightjarPack.now() >= _strikes_after and pack.may_strike(body)
	if not is_ready:
		var station: Vector2 = pack.station(body, prey.global_position)
		if _burns(station, level):
			body.mover.stop()
			body.mover.face(prey.global_position)
		else:
			body.mover.go_to(station, chase_speed())
		return
	if can_attack(prey):
		body.set_state(Infected.State.ATTACK)
		return
	var close: float = body.def.attack_range_m * tuning.number("move.stop_share")
	# Every order to go somewhere clears the facing, so one that stands close enough only turns.
	if at.distance_to(prey.global_position) <= Units.m(close):
		body.mover.stop()
		body.mover.face(prey.global_position)
	else:
		body.mover.go_to(prey.global_position, chase_speed(), close)


func _go_to_link(climbs: NightjarClimbMap) -> void:
	var start: Vector2 = climbs.location.cell_to_world(_link.from)
	if body.global_position.distance_to(start) > Units.m(body.def.param("leap_from_m")):
		body.mover.go_to(start, chase_speed(), 0.2)
		return
	var landing: Vector2 = climbs.location.cell_to_world(_link.to)
	if _burns(landing, _link.to_level):
		pack.break_off(landing)
		return
	body.mover.stop()
	body.velocity = Vector2.ZERO
	_leap_from = body.global_position
	_leap_to = landing
	_leap_seconds = 0.0
	var metres: float = Units.to_metres(_leap_from.distance_to(_leap_to))
	_leap_length = maxf(metres / body.def.param("leap_mps"), body.def.param("leap_seconds_min"))
	if not _leap_from.is_equal_approx(_leap_to):
		body.global_rotation = _leap_from.angle_to_point(_leap_to)


## Through the air no wall counts. It arrives on the new level half way.
func _leap(delta: float) -> void:
	var before: float = _leap_seconds
	_leap_seconds += delta
	var share: float = minf(_leap_seconds / _leap_length, 1.0)
	body.global_position = _leap_from.lerp(_leap_to, share)
	if before < _leap_length / 2.0 and _leap_seconds >= _leap_length / 2.0:
		if _link.to_level != LevelBody.level_of(body):
			# Changing its place in the tree has to wait until the physics step is over.
			WorldRoot.current(body.get_tree()).change_level.call_deferred(body, _link.to_level)
	if share >= 1.0:
		_leap_to = Vector2.INF
		_link = null
		body.mover.step_aside(pack.prey() if pack != null else null)


func _climb_map() -> NightjarClimbMap:
	var place: MapLocation = NightMapGrid.location_at(body.get_tree(), body.global_position)
	return NightjarClimbMap.of(place) if place != null else null


## A game saved during a leap may have left it inside a wall.
func _settle() -> void:
	_has_settled = true
	var climbs: NightjarClimbMap = _climb_map()
	if climbs != null:
		body.global_position = climbs.settle(body.global_position, LevelBody.level_of(body))
