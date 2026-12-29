class_name StealthSense
extends RefCounted
## How well a creature that is not yet hunting notices the player. The same rules hold for
## infected and humans.


## Range in metres at which a creature sees somebody this visible.
static func reach_m(def: EnemyDef, visibility: float) -> float:
	return def.sight_range_m * lerpf(def.dark_sight_share, 1.0, visibility)


## How fast somebody in plain view is noticed, 0 beyond the reach. The creature's
## `notice_seconds` divided by this is the time it takes.
static func rate(def: EnemyDef, distance_m: float, visibility: float) -> float:
	var reach: float = reach_m(def, visibility)
	if distance_m > reach:
		return 0.0
	var far_share: float = Content.tuning(&"stealth").number("notice.far_share")
	return lerpf(1.0, far_share, distance_m / reach)


## Seconds in plain view until a creature is certain. INF when it never is.
static func seconds_to_notice(def: EnemyDef, distance_m: float, visibility: float) -> float:
	var speed: float = rate(def, distance_m, visibility)
	return def.notice_seconds / speed if speed > 0.0 else INF


## Corrects `base`, the creature's own judgement, for what the player does to stay hidden.
static func judge(watcher: StealthWatcher, candidate: Node2D, base: float) -> float:
	if base <= 0.0 or watcher == null or watcher.is_hunting():
		return base
	var crouch: StealthCrouch = StealthCrouch.of(candidate)
	var senses: SensesSystem = SensesSystem.current(candidate.get_tree())
	if crouch == null or senses == null:
		return base
	var tuning: TuningTable = Content.tuning(&"stealth")
	var body: Node2D = watcher.body
	var offset: Vector2 = candidate.global_position - body.global_position
	var distance_m: float = Units.to_metres(offset.length())
	if distance_m <= tuning.number("notice.touch_m"):
		var angle: float = absf(angle_difference(body.global_rotation, offset.angle()))
		var is_behind: bool = angle > deg_to_rad(watcher.def().sight_angle_deg) / 2.0
		# Soft steps get right up to somebody's back.
		return 0.0 if is_behind and crouch.is_sneaking else base
	if crouch.is_sneaking and is_behind_cover(body, candidate):
		return 0.0
	var result: float = rate(watcher.def(), distance_m, senses.visibility) * watcher.attention()
	return result * tuning.number("crouch.attention") if crouch.is_sneaking else result


## Whether something low, such as a car or a fence, stands close in front of the target. One
## who stands right at it looks over it.
static func is_behind_cover(viewer: Node2D, target: Node2D) -> bool:
	var tuning: TuningTable = Content.tuning(&"stealth")
	var level: Layers.Level = LevelBody.level_of(target)
	# From the target, because what counts is the last thing in the way.
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		target.global_position, viewer.global_position, Layers.bit(Layers.Category.LOW, level)
	)
	var hit: Dictionary = target.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var at: Vector2 = hit["position"]
	return (
		at.distance_to(target.global_position) <= Units.m(tuning.number("cover.near_m"))
		and at.distance_to(viewer.global_position) >= Units.m(tuning.number("cover.look_over_m"))
	)
