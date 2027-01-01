class_name TorchShaft
extends Polygon2D
## Thin light scattered back by air in the player's beam. Each ray ends at a solid on
## the torch's level. Darkness and fog change its appearance without lighting a target.

const RAYS := 32
var _source: TorchLight
var _last := Transform2D.IDENTITY
var _again := 0.


func _ready() -> void:
	_source = get_parent() as TorchLight
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow
	z_index = 42
	hide()


func _physics_process(delta: float) -> void:
	var lighting := LightingSystem.current(get_tree())
	visible = (
		_source.enabled
		and lighting != null
		and lighting.presented
		and lighting.view_level == LevelBody.level_of(_source)
	)
	if not visible:
		_again = 0.
		return
	var haze := lighting.fog * .08 + lighting.rain * .018
	var dust := .015 * (1. - lighting.daylight())
	color = Color(_source.color, clampf(dust + haze, 0., .11))
	if color.a <= 0.001:
		hide()
		return
	_again -= delta
	if _again > 0. and _last == global_transform and texture == _source.texture:
		return
	_again = .06
	_last = global_transform
	texture = _source.texture
	var end := Units.m(_source.radius_m)
	var opening := deg_to_rad(_source.cone_degrees)
	var points := PackedVector2Array([Vector2.ZERO])
	var space := get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(
		global_position, global_position, Layers.bit(Layers.Category.SOLID, lighting.view_level)
	)
	for i: int in RAYS + 1:
		var local := Vector2.from_angle(opening * (float(i) / RAYS - .5)) * end
		ray.to = to_global(local)
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			local = to_local(hit["position"] as Vector2)
		if local.length_squared() > 0.01:
			points.append(local)
	if points.size() < 3:
		hide()
		_again = 0.
		return
	var mapping := PackedVector2Array()
	for point: Vector2 in points:
		mapping.append((point / end + Vector2.ONE) * texture.get_size() * .5)
	uv = mapping
	polygon = points
