class_name TraversalClimber
extends Node
## Gives an infected the moves that its type is tagged for: `vaults` over low obstacles,
## `climbs` after prey that changed height level. TraversalSystem adds it.

const NAME: StringName = &"TraversalClimber"
const VAULTS: StringName = &"vaults"
const CLIMBS: StringName = &"climbs"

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
var _link: TraversalLink = null
var _pursue_left: float = 0.0


func _init() -> void:
	name = NAME


func _ready() -> void:
	_body = get_parent() as Infected
	_agent = _body.get_node("Agent") as NavigationAgent2D
	vaults = vaults or _body.def.has_tag(VAULTS)
	climbs = climbs or _body.def.has_tag(CLIMBS)
	_probe = TraversalProbe.new(_body, Units.m(_body.def.radius_m))
	for child: Node in _body.get_children():
		if child is ArtRig:
			_rig = child as ArtRig
	_body.speed_modifiers.append(_speed_factor)
	LevelBody.follow(self, _apply_level)


func _physics_process(delta: float) -> void:
	if _body.state == Infected.State.DEAD:
		return
	if _climb_left > 0.0:
		_climb(delta)
	elif _is_vaulting:
		_vault(delta)
	else:
		if climbs:
			_pursue(delta)
		var frame: int = Engine.get_physics_frames() + int(get_instance_id() % 7)
		if vaults and frame % _tuning.integer("infected.check_frames") == 0:
			_look_for_a_fence()


func is_vaulting() -> bool:
	return _is_vaulting


func is_climbing() -> bool:
	return _climb_left > 0.0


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


## Prey on another level cannot be seen, so it runs for the way that leads there.
func _pursue(delta: float) -> void:
	var sense: InfectedPerception = _body.perception
	var target: Node2D = sense.valid_target()
	if target == null or _body.state != Infected.State.CHASE:
		return
	if LevelBody.level_of(target) == LevelBody.level_of(_body):
		_pursue_left = _tuning.number("infected.climb_pursue_seconds")
		return
	_pursue_left -= delta
	_link = _best_link(target) if _pursue_left > 0.0 else null
	if _link == null:
		return
	sense.last_known = _link.global_position
	sense.unseen_seconds = 0.0
	sense.awareness = 1.0
	var reach: float = Units.m(_tuning.number("infected.climb_reach_m"))
	if _body.global_position.distance_to(_link.global_position) <= reach:
		_climb_left = _tuning.number("infected.climb_seconds")


func _climb(delta: float) -> void:
	if not is_instance_valid(_link) or _body.state == Infected.State.STAGGER:
		_climb_left = 0.0
		_swell(0.0)
		return
	_climb_left -= delta
	# A climb is not a loss of interest.
	_body.perception.unseen_seconds = 0.0
	_body.perception.awareness = 1.0
	_swell(1.0 - _climb_left / _tuning.number("infected.climb_seconds"))
	if _climb_left <= 0.0:
		_swell(0.0)
		_change_level.call_deferred(_link.global_position, _link.target_level())


func _change_level(at: Vector2, level: Layers.Level) -> void:
	if not _body.is_inside_tree():
		return
	_body.global_position = at
	WorldRoot.current(get_tree()).change_level(_body, level)
	var target: Node2D = _body.perception.valid_target()
	if target != null:
		_body.perception.alert_to(target)


## The shortest way round by one ladder, pipe, ledge, staircase or hatch.
func _best_link(target: Node2D) -> TraversalLink:
	var from: Layers.Level = LevelBody.level_of(_body)
	var to: Layers.Level = LevelBody.level_of(target)
	var best: TraversalLink = null
	var shortest: float = INF
	for node: Node in get_tree().get_nodes_in_group(TraversalLink.GROUP):
		var link: TraversalLink = node as TraversalLink
		if (
			link.kind() == &"zipline"
			or LevelBody.level_of(link) != from
			or link.target_level() != to
		):
			continue
		var length: float = (
			_body.global_position.distance_to(link.global_position)
			+ link.global_position.distance_to(target.global_position)
		)
		if length < shortest:
			best = link
			shortest = length
	return best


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
