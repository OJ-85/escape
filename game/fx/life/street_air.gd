class_name StreetAir
extends Node2D
## A sparse sheet of drifting motes. Moving the beam reveals different grains.

var dust := PackedVector2Array()
var opacity := PackedFloat32Array()
var gnats := PackedVector2Array()


func _ready() -> void:
	var ink := CanvasItemMaterial.new()
	ink.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = ink


func sample(
	seconds: float, viewer: Vector2, level: Layers.Level, view: Rect2, sight: SightField
) -> void:
	z_index = Layers.z_for(level) + 10
	var empty := dust.is_empty() and gnats.is_empty()
	dust.clear()
	opacity.clear()
	gnats.clear()
	var beam: TorchLight = null
	for node: Node in get_tree().get_nodes_in_group(Groups.LIGHT_SOURCE):
		var lamp := node as WorldLight
		if lamp == null or not lamp.enabled or not lamp.is_visible_in_tree():
			continue
		if lamp is TorchLight and LevelBody.level_of(lamp) == level:
			beam = lamp
		elif (
			lamp.get_parent() is MapLight
			and view.has_point(lamp.global_position)
			and LevelBody.level_of(lamp) == level
		):
			_swarm(lamp.global_position, seconds, view, sight)
	if view.has_point(viewer):
		_float_dust(viewer, seconds, view, sight, beam)
	if not empty or not dust.is_empty() or not gnats.is_empty():
		queue_redraw()


func _swarm(centre: Vector2, time: float, view: Rect2, sight: SightField) -> void:
	if sight != null and not sight.reaches(centre):
		return
	for i: int in 5:
		var t := time * (2.5 + 0.21 * i) + i * 2.4 + centre.x
		var point := centre + Vector2.from_angle(t) * (12 + 6 * sin(3.2 * t))
		if view.has_point(point) and (sight == null or sight.reaches(point)):
			gnats.append(point)


func _float_dust(
	centre: Vector2, time: float, view: Rect2, sight: SightField, beam: TorchLight
) -> void:
	# Two scales of a repeating world lattice. A stationary viewer sees slow eddies.
	for i: int in 32 if beam != null else 12:
		var near := i < 12
		var span := 92.0 if near else Units.m(12.0)
		var t := time * 0.88 + i * 2.7
		var spot := (
			Vector2(0.618 * i, 0.383 * i * i) * span
			+ Vector2(7 * sin(t), -3 * time + 5 * cos(1.7 * t))
		)
		var anchor := (
			centre if near else centre + Vector2.from_angle(beam.global_rotation) * span * 0.35
		)
		var offset := (spot - anchor).posmod(span) - Vector2.ONE * (span * 0.5)
		var point := anchor + offset
		if not view.has_point(point):
			continue
		var light := beam.strength_at(point) if beam != null else 0.0
		var alpha := (0.25 if near else 0.0) + light * 0.59
		alpha *= 1.0 - smoothstep(span * 0.34, span * 0.5, offset.length())
		if alpha > 0.04 and (sight == null or sight.reaches(point)):
			dust.append(point)
			opacity.append(alpha)


func _draw() -> void:
	for i: int in dust.size():
		draw_circle(dust[i], 0.92, Color(1.0, 0.93, 0.73, opacity[i]))
	for point: Vector2 in gnats:
		draw_circle(point, 1.35, Color("f5ca917c"))
		draw_circle(point, 0.8, Color("372c25"))
