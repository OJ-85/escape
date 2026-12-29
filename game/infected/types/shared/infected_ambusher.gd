class_name InfectedAmbusher
extends InfectedTypeBehaviour
## Base of the types that lie in wait. The state DORMANT is the ambush: it holds still, ignores
## noises and springs on prey that comes close. After a hunt it goes back to its hiding place.


## Whether it hides at the moment.
func is_waiting() -> bool:
	return body.state == Infected.State.DORMANT


func hear(noise: NoiseEvent, loudness: float) -> void:
	if not is_waiting():
		super(noise, loudness)


## The nearest prey in reach on its level with nothing in between, seen or not.
func nearest_prey(reach_m: float) -> Node2D:
	var level: Layers.Level = LevelBody.level_of(body)
	var best: Node2D = null
	var best_distance: float = Units.m(reach_m)
	for candidate: Node2D in body.system.targets():
		if LevelBody.level_of(candidate) != level or not body.system.may_target(body, candidate):
			continue
		var health: HealthComponent = HealthComponent.of(candidate)
		if health != null and health.is_dead():
			continue
		var at: Vector2 = candidate.global_position
		var distance: float = body.global_position.distance_to(at)
		if distance <= best_distance and SightQuery.is_clear(body, body.global_position, at, level):
			best = candidate
			best_distance = distance
	return best


func _think_dormant(_delta: float) -> void:
	var prey: Node2D = nearest_prey(body.def.param("ambush_reach_m"))
	if prey != null:
		body.perception.alert_to(prey)
		start_special()


## Never wanders: back to the hiding place, or hides here when the way is barred.
func _think_idle(delta: float) -> void:
	if _notice(delta):
		return
	var near: float = tuning.number("move.home_arrive_m")
	var is_home: bool = body.global_position.distance_to(body.home) <= Units.m(near) * 1.5
	if is_home or (state_seconds > 1.0 and not body.mover.moving):
		body.set_state(Infected.State.DORMANT)
	else:
		body.mover.go_to(body.home, body.def.investigate_speed_mps, near)
