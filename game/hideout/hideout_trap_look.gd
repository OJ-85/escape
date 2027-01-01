class_name HideoutTrapLook
extends RefCounted


static func refresh(node: Node2D, id: StringName, dirty: bool, spring: bool) -> void:
	var base := node.get_child(0) as Sprite2D
	if dirty or spring:
		var rag := ThingMotion.part(node, &"sprite.world.trap_rag")
		rag.light_mask = base.light_mask
		if spring:
			var snag := rag.create_tween()
			snag.tween_property(rag, "position", Vector2.ZERO, .13).from(Vector2(-5., -4.))
			if not dirty:
				snag.tween_property(rag, "modulate:a", 0., .21).set_delay(.18)
				snag.tween_callback(rag.queue_free)
	if not spring:
		return
	if id == &"fitting.trap_jaws":
		base.texture = Assets.texture(&"sprite.world.trap_plate")
		for side: int in [-1, 1]:
			var jaw := ThingMotion.part(node, &"sprite.world.jaw_half")
			jaw.light_mask = base.light_mask
			jaw.flip_v = side < 0
			var snap := jaw.create_tween()
			snap.tween_property(jaw, "scale:y", .025, .09).set_trans(Tween.TRANS_QUAD).set_ease(
				Tween.EASE_IN
			)
			snap.tween_property(jaw, "scale:y", .055, .055)
			snap.tween_property(jaw, "scale:y", .04, .04)
	elif id == &"fitting.trap_spikes":
		var drive := base.create_tween()
		drive.tween_property(base, "scale", Vector2.ONE * .32, .055)
		drive.tween_property(base, "scale", Vector2.ONE * Units.ART_SCALE, .13)
	elif id == &"fitting.trap_fire":
		var flash := base.create_tween()
		flash.tween_property(base, "self_modulate", Color.WHITE, .2).from(Color(3., 1.5, .4))
