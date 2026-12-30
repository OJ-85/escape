class_name ForemanBehaviour
extends InfectedTypeBehaviour
## The Foreman wears steel plate that turns almost every blow. Burning gas or the load of a crane
## cracks it for a while, and every crack leaves a gap that stays. He keeps his floor in order:
## when a gas valve is open, he walks to it and shuts it, which is where to catch him. Near prey
## he slams the ground around him. For the last third the plate is off and the fight turns around:
## he tears the valves open, leaves the torn cables live and runs his prey down through the fire,
## until he is out of breath.
## See docs/features/foreman.md.

const SHAKE: float = 0.7
const SHAKE_SECONDS: float = 0.35
## What `meta.industrial` says about hits that crack the plate. Current does not.
const CRACKING: Array[StringName] = [&"blast", &"load"]
## In these states he can turn to a valve.
const FREE: Array[Infected.State] = [
	Infected.State.IDLE, Infected.State.INVESTIGATE, Infected.State.CHASE
]

## How many times the plate was cracked.
var cracks: int = 0

var _cracked_seconds: float = 0.0
var _until_daze: float = 0.0
## The open valve he is after, or null.
var _valve: IndustrialValve = null
## How often he has struck the wheel of an open valve.
var _blows: int = 0
var _ring: ForemanRing = null
var _is_bare: bool = false
## Seconds he can still run before he has to stand and breathe.
var _breath: float = 0.0


func setup(infected: Infected) -> void:
	super(infected)
	var health: HealthComponent = HealthComponent.of(body)
	health.modifiers.append(_take_hit)
	# Loading a save sets him up a second time.
	for old: Node in body.find_children("*", "ForemanRing", false, false):
		old.queue_free()
	_ring = ForemanRing.new()
	_ring.setup(Units.m(body.def.param("slam_radius_m")), LevelBody.level_of(body))
	body.add_child(_ring)


func is_cracked() -> bool:
	return _cracked_seconds > 0.0


## Dazed, or getting up from a blow.
func is_open() -> bool:
	var is_spent: bool = body.state == Infected.State.ATTACK and _phase == AttackPhase.RECOVER
	return body.state == Infected.State.STAGGER or is_spent


## The last third, without the plate.
func is_bare() -> bool:
	return _is_bare


## Hurt badly, he hurries.
func chase_speed() -> float:
	return super() * _hurry()


## Share of a blow that comes through the plate after so many cracks.
static func plate_share(whole: float, loss: float, count: int) -> float:
	return minf(whole + loss * count, 1.0)


func think(delta: float) -> void:
	_valve = null if _is_bare else _open_valve()
	if body.state == Infected.State.DORMANT and _valve != null:
		body.play(body.def.sound_notice)
		body.set_state(Infected.State.IDLE)
	if _valve != null and body.state in FREE:
		_go_for_the_valve()
		return
	super(delta)


func act(delta: float) -> void:
	super(delta)
	_cracked_seconds = maxf(_cracked_seconds - delta, 0.0)
	_until_daze = maxf(_until_daze - delta, 0.0)
	_mind_the_last_stand(delta)
	var winds_up: bool = (
		is_special() and body.state == Infected.State.ATTACK and _phase == AttackPhase.WINDUP
	)
	var whole: float = body.def.param("special_windup_s")
	_ring.show_share(1.0 - _timer / whole if winds_up else 0.0)


func wants_special(target: Node2D) -> bool:
	var distance: float = _distance_m(target)
	if distance < body.def.param("slam_nearest_m") or distance > body.def.param("slam_reach_m"):
		return false
	var level: Layers.Level = LevelBody.level_of(body)
	return SightQuery.is_clear(body, body.global_position, target.global_position, level)


# --- The last stand


func _mind_the_last_stand(delta: float) -> void:
	if body.state == Infected.State.DORMANT or body.state == Infected.State.DEAD:
		return
	var health: HealthComponent = HealthComponent.of(body)
	if not _is_bare and health.health <= health.max_health * body.def.param("bare_below"):
		_throw_off_the_plate()
	if not _is_bare:
		return
	if body.state == Infected.State.IDLE or body.state == Infected.State.INVESTIGATE:
		# Hiding and waiting is no way out of it.
		_look_for_the_culprit()
		if body.perception.valid_target() != null:
			body.set_state(Infected.State.CHASE)
	if body.state != Infected.State.CHASE or not body.mover.moving:
		return
	_breath -= delta
	if _breath <= 0.0:
		_breath = body.def.param("breath_s")
		_cracked_seconds = body.def.param("winded_s")
		cry("daze")
		CombatBody.of(body).stagger(_cracked_seconds)


func _throw_off_the_plate() -> void:
	_is_bare = true
	_valve = null
	_breath = body.def.param("breath_s")
	var level: Layers.Level = LevelBody.level_of(body)
	Services.audio.play_at(&"sfx.foreman.crack", body.global_position, level)
	Events.fx.effect_requested.emit(&"fx.debris", body.global_position, level, {})
	Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS)
	cry("special")
	for valve: IndustrialValve in _valves():
		if not valve.plant.is_open(valve.line):
			valve.turn()
	_leave_the_cables_live(level)
	_look_for_the_culprit()


## The wiring feeds only a few circuits, so whatever else hangs on it goes off first.
func _leave_the_cables_live(level: Layers.Level) -> void:
	var torn: Array[StringName] = []
	var switches: Array[IndustrialSwitch] = []
	for node: Node in body.get_tree().get_nodes_in_group(Groups.ENTITY):
		if node is IndustrialSpark and (node as IndustrialSpark).level() == level:
			torn.append((node as IndustrialSpark).circuit)
		elif node is IndustrialSwitch and (node as IndustrialSwitch).level() == level:
			switches.append(node as IndustrialSwitch)
	for wants_live: bool in [false, true]:
		for switch: IndustrialSwitch in switches:
			var is_torn: bool = switch.circuit in torn
			if is_torn == wants_live and switch.plant.is_live(switch.circuit) != wants_live:
				switch.use()


# --- The valves


## Those on his floor.
func _valves() -> Array[IndustrialValve]:
	var result: Array[IndustrialValve] = []
	for node: Node in body.get_tree().get_nodes_in_group(Groups.ENTITY):
		var valve: IndustrialValve = node as IndustrialValve
		if valve != null and valve.level() == LevelBody.level_of(body):
			result.append(valve)
	return result


func _open_valve() -> IndustrialValve:
	var best: IndustrialValve = null
	var best_distance: float = INF
	for valve: IndustrialValve in _valves():
		var distance: float = _distance_m(valve)
		if valve.plant.is_open(valve.line) and distance < best_distance:
			best = valve
			best_distance = distance
	return best


func _go_for_the_valve() -> void:
	var near: Node2D = body.perception.valid_target()
	if _distance_m(_valve) <= body.def.param("valve_reach_m"):
		_obstacle = _valve
		body.set_state(Infected.State.ATTACK)
	elif near != null and can_attack(near):
		body.set_state(Infected.State.ATTACK)
	else:
		body.mover.go_to(_valve.global_position, body.def.param("to_valve_mps") * _hurry())


func _act_attack(delta: float) -> void:
	var was_winding_up: bool = _phase == AttackPhase.WINDUP
	super(delta)
	var strikes: bool = was_winding_up and _phase == AttackPhase.ACTIVE and not is_special()
	var valve: IndustrialValve = _obstacle as IndustrialValve
	if not strikes or valve == null or not valve.plant.is_open(valve.line):
		return
	# The wheel is stiff, which gives the gas time to gather around him.
	_blows += 1
	if _blows >= body.def.param("valve_blows"):
		_blows = 0
		valve.turn()
		_look_for_the_culprit()
	else:
		var level: Layers.Level = LevelBody.level_of(body)
		Services.audio.play_at(&"sfx.industrial.valve", valve.global_position, level)


## Somebody opened that valve. He goes after whoever is on his floor.
func _look_for_the_culprit() -> void:
	for node: Node in body.get_tree().get_nodes_in_group(Groups.PLAYER):
		var player: Node2D = node as Node2D
		if player != null and _distance_m(player) <= body.def.param("culprit_reach_m"):
			body.perception.alert_to(player)
			return


# --- The slam


func _special_begins() -> void:
	var level: Layers.Level = LevelBody.level_of(body)
	NoiseEmitter.of(body).emit_noise(&"noise.foreman.slam")
	Events.fx.effect_requested.emit(&"fx.industrial.landing", body.global_position, level, {})
	Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS)
	for box: Hurtbox in _boxes_around(Units.m(body.def.param("slam_radius_m")), level):
		var info: DamageInfo = DamageInfo.create(
			body.def.param("slam_damage"), DamageInfo.BLUNT, body, body.def.team
		)
		info.direction = body.global_position.direction_to(box.global_position)
		info.position = box.global_position
		info.knockback = body.def.param("slam_knockback_m")
		info.stagger = body.def.param("slam_stagger")
		info.level = level
		info.meta[&"enemy"] = body.def.id
		box.receive(info)


## The hurtboxes in a circle around him. Walls protect.
func _boxes_around(reach: float, level: Layers.Level) -> Array[Hurtbox]:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = reach
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, body.global_position)
	query.collision_mask = Layers.bit(Layers.Category.HURTBOX, level)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var result: Array[Hurtbox] = []
	for hit: Dictionary in body.get_world_2d().direct_space_state.intersect_shape(query):
		var box: Hurtbox = hit["collider"] as Hurtbox
		if box == null or Components.entity_of(box).is_in_group(Groups.INFECTED):
			continue
		if SightQuery.is_clear(body, body.global_position, box.global_position, level):
			result.append(box)
	return result


# --- The plate


func _take_hit(info: DamageInfo) -> void:
	# Loading a save gives the body a new behaviour, and the old one must not count as well.
	if body.behaviour != self or info.type == DamageInfo.FALL:
		return
	if info.meta.get(IndustrialThing.META, &"") in CRACKING:
		info.amount *= body.def.param("machine_factor")
		_crack()
	elif is_cracked():
		info.amount *= body.def.param("cracked_factor")
		if info.type == DamageInfo.SLASH:
			info.amount *= body.def.param("cracked_slash_factor")
	elif _is_bare:
		info.amount *= body.def.param("bare_factor")
	else:
		var whole: float = body.def.param("plate_factor")
		info.amount *= plate_share(whole, body.def.param("plate_loss"), cracks)


func _crack() -> void:
	var level: Layers.Level = LevelBody.level_of(body)
	_cracked_seconds = body.def.param("cracked_s")
	if _until_daze > 0.0:
		return
	_until_daze = body.def.param("daze_rest_s")
	cracks += 1
	_look_for_the_culprit()
	cry("daze")
	Services.audio.play_at(&"sfx.foreman.crack", body.global_position, level)
	Events.fx.effect_requested.emit(&"fx.sparks", body.global_position, level, {})
	CombatBody.of(body).stagger.call_deferred(body.def.param("daze_s"))


func _hurry() -> float:
	if _is_bare:
		return body.def.param("bare_speed")
	var health: HealthComponent = HealthComponent.of(body)
	var is_raging: bool = health.health <= health.max_health * body.def.param("rage_below")
	return body.def.param("rage_speed") if is_raging else 1.0
