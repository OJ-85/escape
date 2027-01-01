class_name ThingMotion
extends RefCounted
## Visuals live under the uncollidable Visual branch, in game pixels.


static func part(parent: Node2D, id: StringName, at: Vector2 = Vector2.ZERO) -> Sprite2D:
	var piece: Sprite2D = Assets.sprite(id)
	piece.light_mask = parent.light_mask
	piece.position = at
	parent.add_child(piece)
	return piece


static func impact(node: Node2D, push: Vector2, source: Node = null) -> float:
	if push.is_zero_approx() and is_instance_valid(source) and source is Node2D:
		push = node.global_position - (source as Node2D).global_position
	return -1.0 if push.rotated(-node.global_rotation).y < 0.0 else 1.0


static func scatter(
	parent: Node2D, id: StringName, side: float, count: int, centre: float = 0.0
) -> void:
	for i: int in count:
		var hand: float = 1.0 if i % 2 else -1.0
		var piece: Sprite2D = part(parent, id, Vector2(centre + hand * (1.0 + i % 6), 0.0))
		var end: Vector2 = Vector2(centre + hand * (3.0 + i * 5 % 14), side * (11.0 + i * 11 % 19))
		piece.rotation = hand * 0.17 * i
		piece.scale *= 0.54 + 0.11 * (i % 4)
		var time: float = 0.19 + 0.03 * (i % 5)
		var flight: Tween = piece.create_tween().set_parallel()
		flight.tween_property(piece, "position", end, time).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT
		)
		flight.tween_property(piece, "rotation", hand * (2.5 + i), time)
		flight.tween_property(piece, "modulate:a", 0.0, 0.12).set_delay(time)
		flight.chain().tween_callback(piece.queue_free)
