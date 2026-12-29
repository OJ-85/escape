class_name InfectedPerception
extends RefCounted
## What one infected knows about its prey: who it sees, how sure it is, and where it last was.

## The entity it is after. May be freed at any time, so read it through valid_target().
var target: Node2D = null
## From 0 (unaware) to 1 (certain). Rises while a target is seen.
var awareness: float = 0.0
var sees_target: bool = false
var last_known: Vector2 = Vector2.ZERO
var unseen_seconds: float = 0.0
## Since it last saw or heard anything of its prey. Its behaviour counts them, also in a fight.
var quiet_seconds: float = 0.0

var _body: Infected = null
var _tuning: TuningTable = Content.tuning(&"infected")


func _init(body: Infected) -> void:
	_body = body


## Range in metres at which a target with this exposure is seen.
static func sight_range_m(def: EnemyDef, exposure: float) -> float:
	return def.sight_range_m * lerpf(def.dark_sight_share, 1.0, exposure)


## The target while it exists and lives, otherwise null.
func valid_target() -> Node2D:
	if not is_instance_valid(target) or not target.is_inside_tree():
		target = null
	elif _is_dead(target):
		target = null
	return target


func look(delta: float) -> void:
	var best: Node2D = null
	var best_rate: float = 0.0
	for candidate: Node2D in _body.system.targets():
		var rate: float = notice_rate(candidate)
		if rate > best_rate:
			best = candidate
			best_rate = rate
	sees_target = best != null
	if sees_target:
		target = best
		last_known = best.global_position
		unseen_seconds = 0.0
		quiet_seconds = 0.0
		awareness = minf(awareness + best_rate * delta / _body.def.notice_seconds, 1.0)
		return
	unseen_seconds += delta
	awareness = maxf(awareness - delta / maxf(_body.def.memory_seconds, 0.1), 0.0)
	# It senses where prey went for a moment, or every corner would shake it off.
	if unseen_seconds <= _tuning.number("sense.track_seconds") and valid_target() != null:
		if LevelBody.level_of(target) == LevelBody.level_of(_body):
			last_known = target.global_position


## How fast a target is noticed: 0 when it is not seen, 1 when it is lit and close.
func notice_rate(candidate: Node2D) -> float:
	var level: Layers.Level = LevelBody.level_of(_body)
	if LevelBody.level_of(candidate) != level or _is_dead(candidate):
		return 0.0
	if not _body.system.may_target(_body, candidate):
		return 0.0
	var offset: Vector2 = candidate.global_position - _body.global_position
	var distance_m: float = Units.to_metres(offset.length())
	var felt: bool = distance_m <= _tuning.number("sense.feel_radius_m")
	var sensor: LightSensor = LightSensor.of(candidate)
	var reach_m: float = sight_range_m(_body.def, sensor.exposure if sensor != null else 1.0)
	if not felt:
		if distance_m > reach_m:
			return 0.0
		var angle: float = absf(angle_difference(_body.global_rotation, offset.angle()))
		if angle > deg_to_rad(_body.def.sight_angle_deg) / 2.0:
			return 0.0
	if not SightQuery.is_clear(_body, _body.global_position, candidate.global_position, level):
		return 0.0
	if felt:
		return 1.0
	return lerpf(1.0, _tuning.number("sense.far_notice_share"), distance_m / reach_m)


## Loudness from 0 to 1, or 0 when it does not hear the noise or does not care.
func loudness_of(noise: NoiseEvent) -> float:
	if noise.team == _body.def.team:
		return 0.0
	var loudness: float = noise.loudness_at(_body.global_position, LevelBody.level_of(_body))
	return loudness if loudness > _body.def.hearing_threshold else 0.0


## Certain at once, such as after being hit.
func alert_to(entity: Node2D) -> void:
	target = entity
	last_known = entity.global_position
	awareness = 1.0
	unseen_seconds = 0.0
	quiet_seconds = 0.0


func forget() -> void:
	target = null
	sees_target = false
	awareness = 0.0


func _is_dead(entity: Node2D) -> bool:
	var health: HealthComponent = HealthComponent.of(entity)
	return health != null and health.is_dead()
