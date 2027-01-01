class_name CombatRemains
extends Sprite2D
## Freeze a small transparent render target. No GPU readback, camera or continuing redraw.

const SIDE := 160
const ZOOM := 2.


static func flatten(rig: ArtRig) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var picture := CombatRemains.new()
	picture.name = "Remains"
	picture.transform = rig.transform
	picture.scale /= ZOOM
	picture.z_index = rig.z_index
	picture.light_mask = rig.socket(&"torso").light_mask
	picture.hide()
	rig.get_parent().add_child(picture)
	picture._capture(rig)


func _capture(rig: ArtRig) -> void:
	var surface := SubViewport.new()
	surface.world_2d = World2D.new()
	surface.disable_3d = true
	surface.transparent_bg = true
	surface.size = Vector2i(SIDE, SIDE)
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(surface)
	var basis := Transform2D(0., Vector2.ONE * ZOOM, 0., Vector2.ONE * SIDE * .5)
	_copy(rig, surface, basis * rig.global_transform.affine_inverse(), Color.WHITE)
	texture = surface.get_texture()
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or not is_instance_valid(rig):
		return
	surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for part: Node in surface.get_children():
		part.queue_free()
	rig.hide()
	show()
	create_tween().tween_property(self, "modulate", Color(.49, .43, .43), 9.)


func _copy(item: Node2D, surface: SubViewport, basis: Transform2D, tint: Color) -> void:
	if not item.visible or item.is_queued_for_deletion():
		return
	tint *= item.modulate
	if item is Sprite2D:
		var part := item as Sprite2D
		if part.texture != null and part.self_modulate.a > 0.:
			var copy := Sprite2D.new()
			copy.transform = basis * part.global_transform
			copy.texture = part.texture
			copy.material = part.material
			copy.centered = part.centered
			copy.offset = part.offset
			copy.region_enabled = part.region_enabled
			copy.region_rect = part.region_rect
			copy.flip_h = part.flip_h
			copy.flip_v = part.flip_v
			copy.modulate = tint * part.self_modulate
			copy.z_index = part.z_index
			surface.add_child(copy)
	for child: Node in item.get_children():
		if child is Node2D:
			_copy(child as Node2D, surface, basis, tint)
