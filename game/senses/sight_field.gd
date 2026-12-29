class_name SightField
extends RefCounted
## What one viewer can see: a cone in front and a small circle around, cut off by walls.
## Rays use the same blockers as SightQuery, so the picture and the rules agree.

var origin: Vector2 = Vector2.ZERO
var facing: float = 0.0
var level: Layers.Level = Layers.Level.STREET
## Multiplies the range. Weather and the player's condition change it.
var range_scale: float = 1.0
## Raises how well the viewer sees in the dark, from 0 (normal) to 1 (as if by day).
var night_vision: float = 0.0

## How far each ray got, in world units. The cone runs from left to right edge, the near
## circle starts at the facing.
var cone_rays: PackedFloat32Array = []
var near_rays: PackedFloat32Array = []

## Read from the tuning file by refresh(), because sees() runs for every creature.
var half_angle: float = 0.0
var full_range: float = 0.0
var near_radius: float = 0.0

var _dark_range: float = 0.0
var _exposure_dark: float = 0.0
var _exposure_lit: float = 0.0
var _tuning: TuningTable = Content.tuning(&"senses")


func _init() -> void:
	refresh()


## Call once per tick, before anything else.
func refresh() -> void:
	half_angle = deg_to_rad(_tuning.number("sight.angle_degrees")) / 2.0
	full_range = Units.m(_tuning.number("sight.range_m")) * range_scale
	near_radius = Units.m(_tuning.number("sight.near_radius_m"))
	_dark_range = minf(Units.m(_tuning.number("sight.dark_range_m")), full_range)
	_exposure_dark = _tuning.number("sight.exposure_dark")
	_exposure_lit = _tuning.number("sight.exposure_lit")


## How far away something this exposed can be seen.
func range_for(exposure: float) -> float:
	var share: float = maxf(smoothstep(_exposure_dark, _exposure_lit, exposure), night_vision)
	return lerpf(_dark_range, full_range, share)


## Whether a point is seen, given how exposed it is.
func sees(near: Node2D, point: Vector2, target_level: Layers.Level, exposure: float) -> bool:
	return (
		covers(point, target_level)
		and origin.distance_to(point) <= maxf(range_for(exposure), near_radius)
		and SightQuery.is_clear(near, origin, point, level)
	)


## Whether a point would be seen in full light with nothing in the way. Cheap. `margin` also
## accepts points that are at most this far outside.
func covers(point: Vector2, target_level: Layers.Level, margin: float = 0.0) -> bool:
	if not _can_look_at(target_level):
		return false
	var place: Vector2 = point - origin
	var distance: float = place.length()
	if distance <= near_radius + margin:
		return true
	if distance > full_range + margin:
		return false
	return absf(angle_difference(facing, place.angle())) <= half_angle + margin / distance


## Whether the rays that were cast last get to a point, give or take the depth of a wall.
func reaches(point: Vector2) -> bool:
	if cone_rays.is_empty() or not covers(point, level):
		return false
	var place: Vector2 = point - origin
	var turned: float = angle_difference(facing, place.angle())
	var rays: PackedFloat32Array = cone_rays
	var share: float = (turned / half_angle + 1.0) / 2.0
	if absf(turned) > half_angle or place.length() <= near_radius:
		rays = near_rays
		share = fposmod(turned / TAU, 1.0)
	var index: int = clampi(roundi(share * (rays.size() - 1)), 0, rays.size() - 1)
	return place.length() <= rays[index] + Units.PER_METRE * 0.5


## Casts the rays that the overlay draws.
func cast(near: Node2D) -> void:
	var half: float = half_angle
	var cone_count: int = _tuning.integer("sight.cone_rays")
	var near_count: int = _tuning.integer("sight.near_rays")
	cone_rays.resize(cone_count)
	near_rays.resize(near_count)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.new()
	query.collision_mask = Layers.mask([Layers.Category.SOLID, Layers.Category.VEIL], level)
	query.collide_with_areas = true
	query.from = origin
	var space: PhysicsDirectSpaceState2D = near.get_world_2d().direct_space_state
	var reach: float = full_range
	for index: int in cone_count:
		var angle: float = facing + lerpf(-half, half, index / (cone_count - 1.0))
		cone_rays[index] = _cast_ray(space, query, angle, reach)
	reach = near_radius
	for index: int in near_count:
		near_rays[index] = _cast_ray(space, query, facing + TAU * index / near_count, reach)


func _cast_ray(
	space: PhysicsDirectSpaceState2D, query: PhysicsRayQueryParameters2D, angle: float, reach: float
) -> float:
	query.to = origin + Vector2.from_angle(angle) * reach
	var hit: Dictionary = space.intersect_ray(query)
	return reach if hit.is_empty() else origin.distance_to(hit["position"] as Vector2)


## From a roof the street is in view, but not the other way round.
func _can_look_at(target_level: Layers.Level) -> bool:
	if level == Layers.Level.ROOF:
		return target_level != Layers.Level.BELOW
	return target_level == level
