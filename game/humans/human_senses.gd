class_name HumanSenses
extends RefCounted
## What one human knows about its foes: who it sees, how sure it is, and where that one last was.
##
## The player is judged by the same visibility score that the senses feature works out, so light,
## crouching, grass and weather hide the player from people as the display says.

## May be freed at any time, so read it through valid_target().
var target: Node2D = null
## From 0 (unaware) to 1 (certain).
var awareness: float = 0.0
var sees_target: bool = false
var last_known: Vector2 = Vector2.ZERO
var unseen_seconds: float = 0.0

var _unit: HumanUnit = null
var _tuning: TuningTable = Content.tuning(&"humans")


func _init(unit: HumanUnit) -> void:
	_unit = unit


## The target while it exists, lives and is still a foe, otherwise null.
func valid_target() -> Node2D:
	if not is_instance_valid(target) or not target.is_inside_tree():
		target = null
	elif not _unit.system.is_foe(_unit, target):
		target = null
	return target


func is_certain() -> bool:
	return awareness >= 1.0


func look(delta: float) -> void:
	var best: Node2D = null
	var best_rate: float = 0.0
	var best_score: float = 0.0
	for candidate: Node2D in _unit.system.foes_of(_unit):
		var rate: float = notice_rate(candidate)
		if rate <= 0.0:
			continue
		var distance_m: float = Units.to_metres(
			_unit.global_position.distance_to(candidate.global_position)
		)
		# The nearest is the most urgent, but it does not waver between two at a like distance.
		var score: float = 1.0 / (1.0 + distance_m)
		if candidate == target:
			score *= _tuning.number("sense.stay_on_target")
		if score > best_score:
			best = candidate
			best_rate = rate
			best_score = score
	sees_target = best != null
	if sees_target:
		target = best
		last_known = best.global_position
		unseen_seconds = 0.0
		awareness = minf(awareness + best_rate * delta / _unit.def.notice_seconds, 1.0)
	else:
		look_away(delta)


## Time passes without a sight of anybody.
func look_away(delta: float) -> void:
	sees_target = false
	unseen_seconds += delta
	awareness = maxf(awareness - delta / maxf(_unit.def.memory_seconds, 0.1), 0.0)


## How fast somebody is noticed: 0 when not seen, 1 when lit and close.
func notice_rate(candidate: Node2D) -> float:
	var level: Layers.Level = _unit.level()
	if LevelBody.level_of(candidate) != level:
		return 0.0
	var offset: Vector2 = candidate.global_position - _unit.global_position
	var distance_m: float = Units.to_metres(offset.length())
	if _unit.is_blind_to(candidate.global_position):
		return 0.0
	var is_felt: bool = distance_m <= _tuning.number("sense.feel_radius_m")
	var reach_m: float = sight_range_m(visibility_of(candidate))
	if not is_felt:
		if distance_m > reach_m:
			return 0.0
		var angle: float = absf(angle_difference(_unit.global_rotation, offset.angle()))
		if angle > deg_to_rad(_unit.def.sight_angle_deg) / 2.0:
			return 0.0
	if not SightQuery.is_clear(_unit, _unit.global_position, candidate.global_position, level):
		return 0.0
	if is_felt:
		return 1.0
	return lerpf(1.0, _tuning.number("sense.far_notice_share"), distance_m / reach_m)


## Range in metres at which somebody this visible is seen.
func sight_range_m(visibility: float) -> float:
	var share: float = lerpf(_unit.def.dark_sight_share, 1.0, visibility)
	return _unit.def.sight_range_m * share


static func visibility_of(candidate: Node2D) -> float:
	if candidate.is_in_group(Groups.PLAYER):
		var senses: SensesSystem = SensesSystem.current(candidate.get_tree())
		if senses != null:
			return senses.visibility
	var sensor: LightSensor = LightSensor.of(candidate)
	return sensor.exposure if sensor != null else 1.0


## Certain at once, such as after being hit.
func alert_to(entity: Node2D, at: Vector2 = Vector2.INF) -> void:
	target = entity
	last_known = at if at.is_finite() else entity.global_position
	awareness = 1.0
	unseen_seconds = 0.0


func forget() -> void:
	target = null
	sees_target = false
	awareness = 0.0
