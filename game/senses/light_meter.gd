class_name LightMeter
extends RefCounted
## Measures how lit a place is: the ambient light plus every lamp that reaches it.

## Weaker light than this is not worth a ray.
const FAINT: float = 0.01


## Exposure in x and ultraviolet in y, both from 0 to 1. `subject` is the entity that stands
## there, so that a light it carries counts correctly.
static func measure(
	lighting: LightingSystem, point: Vector2, level: Layers.Level, subject: Node = null
) -> Vector2:
	var exposure: float = lighting.ambient_exposure(point, level)
	var uv: float = 0.0
	for node: Node in lighting.get_tree().get_nodes_in_group(Groups.LIGHT_SOURCE):
		var light: PointLight2D = node as PointLight2D
		if light == null or not light.enabled or not light.is_visible_in_tree():
			continue
		if light.range_item_cull_mask & Layers.light_bit(level) == 0:
			continue
		var world_light: WorldLight = light as WorldLight
		if world_light != null and world_light.carrier != null and world_light.carrier == subject:
			exposure += world_light.carrier_exposure
			continue
		var strength: float = WorldLight.strength_of(light, point)
		if strength < FAINT or not _reaches(light, point, level):
			continue
		exposure += strength
		if world_light != null:
			uv += strength * world_light.uv
	return Vector2(clampf(exposure, 0.0, 1.0), clampf(uv, 0.0, 1.0))


## Only walls stop light. Smoke and crops hide things without darkening them.
static func _reaches(light: PointLight2D, point: Vector2, level: Layers.Level) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		light.global_position, point, Layers.bit(Layers.Category.SOLID, level)
	)
	return light.get_world_2d().direct_space_state.intersect_ray(query).is_empty()
