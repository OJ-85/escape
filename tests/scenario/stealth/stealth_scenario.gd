class_name StealthScenario
extends ScenarioTest
## Base of the stealth scenarios: puts creatures where they are wanted and keeps them there.


func add(id: StringName, metres: Vector2, facing_degrees: float) -> Node2D:
	var creature: Node2D = (sandbox as HumansSandbox).add_enemy(id, metres)
	creature.global_rotation = deg_to_rad(facing_degrees)
	await wait_physics_frames(2)
	return creature


## Creatures stay where they are until something draws them away.
func hold_still() -> void:
	Content.tuning(&"infected").override("idle.wander_radius_m", 0.0)
	Content.tuning(&"humans").override("idle.wander_radius_m", 0.0)


func after_each() -> void:
	Content.tuning(&"infected").clear_overrides()
	Content.tuning(&"humans").clear_overrides()
	super()


func watcher(creature: Node2D) -> StealthWatcher:
	return StealthSystem.current(get_tree()).watcher_of(creature)


func at_m(x: float, y: float) -> Vector2:
	return Vector2(x, y) * Units.PER_METRE
