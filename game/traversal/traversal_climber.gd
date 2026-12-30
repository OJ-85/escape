class_name TraversalClimber
extends Node
## Gives an infected the moves that its type is tagged for: `vaults` over low obstacles,
## `climbs` ladders, pipes and ledges after prey that changed height level. Everybody can use
## stairs. TraversalSystem adds it.

const NAME: StringName = &"TraversalClimber"
const VAULTS: StringName = &"vaults"
const CLIMBS: StringName = &"climbs"
const STAIRS: StringName = &"stairs"
const HUNTING: Array[Infected.State] = [
	Infected.State.CHASE, Infected.State.ATTACK, Infected.State.STAGGER
]
## Links leave and return with their part of the map, so it looks again this often.
const SEARCH_SECONDS: float = 0.4
const MOST_TRIED: int = 4
## Physics frames between two thoughts about prey on another level.
const PURSUE_FRAMES: int = 3

var vaults: bool = false
var climbs: bool = false

var _body: Infected = null
var _agent: NavigationAgent2D = null
var _rig: ArtRig = null
var _probe: TraversalProbe = null
var _tuning: TuningTable = Content.tuning(&"traversal")
var _is_vaulting: bool = false
var _vault_seconds: float = 0.0
var _vault_from: Vector2 = Vector2.ZERO
var _climb_left: float = 0.0
var _climb_length: float = 1.0
var _climb_from: Layers.Level = Layers.Level.STREET
## Has reached the edge above, with its hands full.
var _is_hanging: bool = false
var _link: TraversalLink = null
var _can_use_link: bool = false
var _until_search: float = 0.0
var _pursue_left: float = 0.0
var _wait_left: float = 0.0
var _turn: int = int(get_instance_id() % 7)


func _init() -> void:
	name = NAME


func _ready() -> void:
	_body = get_parent() as Infected
	_agent = _body.get_node("Agent") as NavigationAgent2D
	vaults = vaults or _body.def.has_tag(VAULTS)
	climbs = climbs or _body.def.has_tag(CLIMBS)
	_pursue_left = _tuning.number("infected.climb_pursue_seconds")
	_wait_left = _tuning.number("infected.gather_seconds")
	_probe = TraversalProbe.new(_body, Units.m(_body.def.radius_m))
	for child: Node in _body.get_children():
		if child is ArtRig:
			_rig = child as ArtRig
	_body.speed_modifiers.append(_speed_factor)
	HealthComponent.of(_body).damaged.connect(_on_damaged)
	LevelBody.follow(self, _apply_level)


func _physics_process(delta: float) -> void:
	if _body.state == Infected.State.DEAD:
		return
	if _climb_left > 0.0:
		_climb(delta)
	elif _is_vaulting:
		_vault(delta)
	else:
		# Each on frames of its own, so that a horde does not think all at once.
		var frame: int = Engine.get_physics_frames() + _turn
		if frame % PURSUE_FRAMES == 0:
			_pursue(delta * PURSUE_FRAMES)
		if vaults and frame % _tuning.integer("infected.check_frames") == 0:
			_look_for_a_fence()


func is_vaulting() -> bool:
	return _is_vaulting


func is_climbing() -> bool:
	return _climb_left > 0.0


## Whether it hangs on the edge of a higher level, where any blow throws it down.
func is_hanging() -> bool:
	return _is_hanging


# --- Vaulting


## Its path leads across the fence, so all it takes is to let the body through for a moment.
func _look_for_a_fence() -> void:
	# Far from the player it glides along its path and meets no fence.
	var is_far: bool = _body.detail == InfectedSystem.Detail.MINIMAL
	if is_far or not _body.mover.moving:
		return
	var at: Vector2 = _body.global_position
	var way: Vector2 = at.direction_to(_agent.get_next_path_position())
	if way == Vector2.ZERO:
		way = Vector2.from_angle(_body.global_rotation)
	var level: Layers.Level = LevelBody.level_of(_body)
	var close: float = _probe.body_radius + TraversalProbe.STEP
	if _probe.blockers(at + way * close, level, TraversalProbe.POINT) == 0:
		return
	if not _probe.ahead(at, way, level, 0.0).is_possible():
		return
	_is_vaulting = true
	_vault_seconds = 0.0
	_vault_from = at
	_body.collision_mask &= ~Layers.bit(Layers.Category.LOW, level)


func _vault(delta: float) -> void:
	_vault_seconds += delta
	var level: Layers.Level = LevelBody.level_of(_body)
	var at: Vector2 = _body.global_position
	var share: float = clampf(at.distance_to(_vault_from) / Units.m(1.8), 0.0, 1.0)
	_swell(sin(share * PI))
	var is_clear: bool = _probe.blockers(at, level, _probe.body_radius) == 0
	var has_crossed: bool = at.distance_to(_vault_from) > Units.PER_METRE
	if is_clear and (has_crossed or _vault_seconds > 0.6):
		_end_vault()
	elif _vault_seconds > _tuning.number("infected.vault_give_up_seconds"):
		# Hit or held on top of the fence. It slips back down.
		_body.global_position = _vault_from
		_end_vault()


func _end_vault() -> void:
	_is_vaulting = false
	_swell(0.0)
	_restore_mask()


# --- Climbing


## Whether this infected knows a way to somebody on another level.
static func can_follow(infected: Infected, target: Node2D) -> bool:
	var climber: TraversalClimber = infected.get_node_or_null(NodePath(NAME)) as TraversalClimber
	return climber != null and climber._best_link(target, true) != null


## Prey on another level cannot be seen, so it runs for the way that leads there. One that
## cannot climb that way waits below for a while.
func _pursue(delta: float) -> void:
	var sense: InfectedPerception = _body.perception
	var target: Node2D = sense.valid_target() if _body.state in HUNTING else null
	if target == null or LevelBody.level_of(target) == LevelBody.level_of(_body):
		_pursue_left = _tuning.number("infected.climb_pursue_seconds")
		_wait_left = _tuning.number("infected.gather_seconds")
		_until_search = 0.0
		return
	if _body.state != Infected.State.CHASE:
		return
	_pursue_left -= delta
	_until_search -= delta
	if _until_search <= 0.0 or not is_instance_valid(_link):
		_until_search = SEARCH_SECONDS
		_link = _best_link(target, true) if _pursue_left > 0.0 else null
		_can_use_link = _link != null
		if _link == null:
			_link = _best_link(target, false)
	if not _can_use_link:
		_wait_left -= delta
	if _link == null or _wait_left <= 0.0:
		return
	sense.last_known = _link.global_position
	sense.unseen_seconds = 0.0
	sense.awareness = 1.0
	var reach: float = Units.m(_tuning.number("infected.climb_reach_m"))
	if _can_use_link and _body.global_position.distance_to(_link.global_position) <= reach:
		_start_climb()


func _start_climb() -> void:
	_climb_length = _tuning.number("infected.climb_seconds")
	if _link.kind() == STAIRS:
		_climb_length = _tuning.number("infected.stairs_seconds")
	_climb_left = _climb_length
	_climb_from = LevelBody.level_of(_body)
	_body.has_hands_full = true
	_body.mover.stop()
	_body.velocity = Vector2.ZERO


## Up to half way it is still on the old level. After that it hangs on the edge of the new one,
## where a blow throws it back down.
func _climb(delta: float) -> void:
	if not is_instance_valid(_link) or _body.state == Infected.State.STAGGER:
		_end_climb()
		return
	var half: float = _climb_length / 2.0
	var before: float = _climb_left
	_climb_left -= delta
	# A climb is not a loss of interest.
	_body.perception.unseen_seconds = 0.0
	_body.perception.awareness = 1.0
	_swell(1.0 - _climb_left / _climb_length)
	if before > half and _climb_left <= half:
		_is_hanging = _link.kind() != STAIRS
		_change_level.call_deferred(_link.global_position, _link.target_level())
	if _climb_left <= 0.0:
		_end_climb()
		_body.mover.step_aside(_body.perception.valid_target())


func _end_climb() -> void:
	_climb_left = 0.0
	_is_hanging = false
	_body.has_hands_full = false
	_swell(0.0)


func _on_damaged(info: DamageInfo) -> void:
	if not _is_hanging or info.amount <= 0.0:
		return
	_end_climb()
	_fall.call_deferred()


func _fall() -> void:
	if not _body.is_inside_tree():
		return
	_change_level(_body.global_position, _climb_from)
	var health: HealthComponent = HealthComponent.of(_body)
	health.apply_damage(DamageInfo.create(_tuning.number("infected.fall_damage"), DamageInfo.FALL))
	_body.stagger(_tuning.number("infected.fall_seconds"))


func _change_level(at: Vector2, level: Layers.Level) -> void:
	if not _body.is_inside_tree():
		return
	_body.global_position = at
	# It stays where the hunt took it, for the way back may be closed to it.
	_body.home = at
	WorldRoot.current(get_tree()).change_level(_body, level)
	var target: Node2D = _body.perception.valid_target()
	if target != null:
		_body.perception.alert_to(target)


## The shortest way round by one ladder, pipe, ledge, staircase or hatch, from whose end the
## target can be reached. With `usable` only what this type can climb.
func _best_link(target: Node2D, usable: bool) -> TraversalLink:
	var from: Layers.Level = LevelBody.level_of(_body)
	var to: Layers.Level = LevelBody.level_of(target)
	var lengths: Dictionary[TraversalLink, float] = {}
	var links: Array[TraversalLink] = []
	for node: Node in get_tree().get_nodes_in_group(TraversalLink.GROUP):
		var link: TraversalLink = node as TraversalLink
		if (
			link.kind() == &"zipline"
			or LevelBody.level_of(link) != from
			or link.target_level() != to
			or usable and not climbs and link.kind() != STAIRS
		):
			continue
		var length: float = (
			_body.global_position.distance_to(link.global_position)
			+ link.global_position.distance_to(target.global_position)
		)
		if length <= Units.m(_tuning.number("infected.climb_detour_m")):
			lengths[link] = length
			links.append(link)
	links.sort_custom(
		func(a: TraversalLink, b: TraversalLink) -> bool: return lengths[a] < lengths[b]
	)
	for link: TraversalLink in links.slice(0, MOST_TRIED):
		if _leads_to(link, target, to):
			return link
	return null


## Roofs have gaps, so not every way up leads to the prey.
func _leads_to(link: TraversalLink, target: Node2D, level: Layers.Level) -> bool:
	var path: PackedVector2Array = NavigationServer2D.map_get_path(
		_body.get_world_2d().navigation_map,
		link.global_position,
		target.global_position,
		true,
		Layers.nav_bit(Layers.NavKind.WALK, level) | Layers.nav_bit(Layers.NavKind.VAULT, level)
	)
	return not path.is_empty() and path[-1].distance_to(target.global_position) < Units.m(1.5)


func _speed_factor() -> float:
	if _climb_left > 0.0:
		return 0.0
	return _tuning.number("infected.vault_speed") if _is_vaulting else 1.0


func _swell(share: float) -> void:
	if _rig != null:
		_rig.scale = Vector2.ONE * (1.0 + share * _tuning.number("infected.vault_swell"))


func _apply_level(level: Layers.Level) -> void:
	if vaults:
		_agent.navigation_layers |= Layers.nav_bit(Layers.NavKind.VAULT, level)


func _restore_mask() -> void:
	var body: LevelBody = LevelBody.of(_body)
	_body.collision_mask = Layers.mask(body.collides_with, body.level)
