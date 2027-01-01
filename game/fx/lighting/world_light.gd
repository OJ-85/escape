class_name WorldLight
extends PointLight2D
## A light in the world: lamp, fire, headlight, UV tube. It lights the picture and counts for
## exposure on its own height level. Rotation 0 shines right.

## Above the ground, in world units. Pictures with a normal map would stay black at 0.
const HEIGHT: float = 110.0

@export var radius_m: float = 6.0
## 1 is as bright as daylight at the centre.
@export var brightness: float = 1.0
## Ultraviolet strength from 0 to 1.
@export var uv: float = 0.0
@export_range(1.0, 360.0) var cone_degrees: float = 360.0
@export var edge_degrees: float = 12.0
## Share of the brightness that flickers. Only the picture flickers, not the exposure.
@export_range(0.0, 1.0) var flicker: float = 0.0
@export var casts_shadow: bool = true

## The entity that carries this light, if any. It is lit by `carrier_exposure` instead of by
## its place in the beam, because the beam starts in front of it.
var carrier: Node = null
var carrier_exposure: float = 0.0

## Optional fixture mask. The rules still read the exact falloff and cone below.
var fixture: StringName = &""

var _reach_squared: float = 0.0
var _flicker_time: float = randf() * 100.0


## Strength of any light at a world position from 0 up, before walls are considered.
static func strength_of(light: PointLight2D, point: Vector2) -> float:
	if light is WorldLight:
		return (light as WorldLight).strength_at(point)
	# A plain PointLight2D has no stated radius, so its picture decides.
	if light.texture == null:
		return 0.0
	var radius: float = light.texture.get_width() * light.texture_scale / 2.0
	return LightShape.strength(light.to_local(point) / radius, PI, 0.0) * light.energy


func _ready() -> void:
	add_to_group(Groups.LIGHT_SOURCE)
	height = HEIGHT
	shadow_enabled = casts_shadow
	shadow_filter = Light2D.SHADOW_FILTER_PCF5
	shadow_filter_smooth = 2.0
	refresh()
	LevelBody.follow(self, _apply_level)


func _process(delta: float) -> void:
	if flicker <= 0.0:
		return
	_flicker_time += delta
	var wave: float = sin(_flicker_time * 11.0) * 0.6 + sin(_flicker_time * 27.0) * 0.4
	var depth: float = flicker * AccessFlash.amount()
	energy = brightness * (1.0 - depth * (0.5 + 0.5 * wave))


## Call after changing the exported values at run time.
func refresh() -> void:
	if fixture != &"":
		texture = Assets.texture(fixture)
	else:
		texture = LightShape.texture(_half_angle(), deg_to_rad(edge_degrees))
	texture_scale = Units.m(radius_m) * 2.0 / texture.get_width()
	energy = brightness
	_reach_squared = Units.m(radius_m) ** 2


func strength_at(point: Vector2) -> float:
	if global_position.distance_squared_to(point) > _reach_squared:
		return 0.0
	var place: Vector2 = to_local(point) / Units.m(radius_m)
	return LightShape.strength(place, _half_angle(), deg_to_rad(edge_degrees)) * brightness


func _half_angle() -> float:
	return deg_to_rad(cone_degrees) / 2.0


func _apply_level(level: Layers.Level) -> void:
	range_item_cull_mask = Layers.light_bit(level)
	shadow_item_cull_mask = Layers.light_bit(level)
