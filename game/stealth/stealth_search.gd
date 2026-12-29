class_name StealthSearch
extends RefCounted
## Picks where somebody looks next for prey that has slipped away.

const TRIES: int = 10


## A place near where the prey was lost, rather onwards than back, and best of all one that the
## searcher cannot see from where it stands.
static func next_place(searcher: Node2D, lost_at: Vector2, heading: Vector2) -> Vector2:
	var tuning: TuningTable = Content.tuning(&"stealth")
	var random: RandomNumberGenerator = Rng.stream(&"stealth")
	var level: Layers.Level = LevelBody.level_of(searcher)
	var spread: float = deg_to_rad(tuning.number("search.spread_degrees"))
	var fallback: Vector2 = lost_at
	for _try: int in TRIES:
		var way: Vector2 = heading.rotated(random.randf_range(-spread, spread))
		var distance: float = random.randf_range(
			tuning.number("search.near_m"), tuning.number("search.far_m")
		)
		var place: Vector2 = lost_at + way * Units.m(distance)
		if not _can_walk(searcher, lost_at, place, level):
			continue
		if not SightQuery.is_clear(searcher, searcher.global_position, place, level):
			return place
		fallback = place
	return fallback


static func _can_walk(near: Node2D, from: Vector2, to: Vector2, level: Layers.Level) -> bool:
	var blockers: int = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP], level
	)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, blockers)
	return near.get_world_2d().direct_space_state.intersect_ray(query).is_empty()
