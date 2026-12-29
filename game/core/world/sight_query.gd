class_name SightQuery
extends RefCounted
## Line-of-sight test shared by the player, infected and humans.


## True when nothing on this level blocks sight between two world positions.
static func is_clear(near: Node2D, from: Vector2, to: Vector2, level: Layers.Level) -> bool:
	var blockers: int = Layers.mask([Layers.Category.SOLID, Layers.Category.VEIL], level)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, blockers)
	query.collide_with_areas = true
	return near.get_world_2d().direct_space_state.intersect_ray(query).is_empty()
