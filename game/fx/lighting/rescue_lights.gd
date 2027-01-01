class_name RescueLights
extends Node2D
## Parked ambulances have two short pools of light and a split roof bar. The glow is
## decorative. It has no light sensor, noise or effect on enemy awareness.

const HEADS: Array[Vector2] = [Vector2(82, -24), Vector2(82, 24)]
const BAR: Array[Vector2] = [Vector2(17, -19), Vector2(17, 19)]
const RED := Color("ea4334")
const BLUE := Color("498cde")
const THROW := 68.
# Drawing queues only a texture RID. Hold both images until the car unloads.
var _pool := Assets.texture(&"sprite.fx.light_round")
var _lens := Assets.texture(&"sprite.fx.light_cone")
var _level: Layers.Level
var _clock := 0.0
var _pulse := 0.0
var _reach := PackedFloat32Array([0., 0.])
var _again := 0.0


static func fit(prop: Sprite2D, level: Layers.Level) -> void:
	if prop.has_node(^"RescueLights"):
		return
	var lights := RescueLights.new()
	lights.name = "RescueLights"
	lights._level = level
	lights.scale = Vector2.ONE / Units.ART_SCALE
	lights.light_mask = prop.light_mask
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lights.material = glow
	lights.hide()
	prop.add_child(lights)


func _physics_process(delta: float) -> void:
	_clock += delta
	var lighting := LightingSystem.current(get_tree())
	visible = (
		lighting != null
		and lighting.presented
		and lighting.view_level == _level
		and MapLight.burns_at(GameClock.hour(), 0.53)
	)
	if not visible or not is_visible_in_tree():
		return
	if not get_viewport_rect().grow(170.).has_point(get_global_transform_with_canvas().origin):
		hide()
		return
	_pulse = 0.0 if AccessFlash.is_calm() else sin(_clock * 4.6) * AccessFlash.amount()
	_again -= delta
	if _again <= 0.:
		_again = .2
		for i: int in HEADS.size():
			_reach[i] = _clear(HEADS[i])
	queue_redraw()


func _clear(at: Vector2) -> float:
	var limit := THROW
	var from := to_global(at)
	var space := get_world_2d().direct_space_state
	for angle: float in [-.24, 0., .24]:
		var end := to_global(at + Vector2.from_angle(angle) * THROW)
		var ray := PhysicsRayQueryParameters2D.create(
			from, end, Layers.bit(Layers.Category.SOLID, _level)
		)
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			limit = minf(limit, from.distance_to(hit["position"] as Vector2))
	return limit


func _draw() -> void:
	for i: int in HEADS.size():
		var extent := Vector2(_reach[i], _reach[i] * .63)
		draw_texture_rect(
			_lens, Rect2(HEADS[i] - extent, extent * 2.), false, Color(1., .85, .56, .27)
		)
		draw_texture_rect(
			_pool, Rect2(HEADS[i] - Vector2(8, 8), Vector2(16, 16)), false, Color("ffdf97")
		)
		var dye := RED if i == 0 else BLUE
		var strength := .62 + (.34 if i == 0 else -.34) * _pulse
		draw_texture_rect(
			_pool,
			Rect2(BAR[i] - Vector2(38, 38), Vector2(76, 76)),
			false,
			Color(dye, strength * .65)
		)
		draw_rect(Rect2(BAR[i] - Vector2(2, 7), Vector2(4, 14)), Color(dye, strength))
