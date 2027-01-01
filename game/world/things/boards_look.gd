class_name BoardsLook
extends RefCounted

var _boards: Array[Node2D] = []


func pose(panel: Node2D, built: bool, fraction: float, animate: bool = true) -> void:
	var count: int = clampi(ceili(3.0 * fraction), 1, 3) if built else 0
	if not animate:
		for old: Node in panel.get_children():
			old.free()
		_boards.clear()
	while _boards.size() > count:
		var old_board: Node2D = _boards.pop_back()
		_split(panel, old_board.position, old_board.rotation)
		old_board.free()
	var first: int = _boards.size()
	while _boards.size() < count:
		var i: int = _boards.size()
		var board: Sprite2D = ThingMotion.part(panel, &"sprite.world.board")
		_boards.append(board)
		var destination: Vector2 = Vector2(0.0, [-5.25, 5.25, 0.0][i])
		var angle: float = [-0.08, 0.08, -0.13][i]
		board.position = destination
		board.rotation = angle
		if not animate:
			continue
		var delay: float = (i - first) * 0.115
		var nail: Tween = board.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT
		)
		board.modulate.a = 0.0
		nail.tween_property(board, "modulate:a", 1.0, 0.025).set_delay(delay)
		(
			nail
			. tween_property(board, "position", destination, 0.105)
			. from(destination + Vector2(3.0, 6.0))
			. set_delay(delay)
		)
		nail.tween_property(board, "rotation", angle, 0.105).from(angle + 0.38).set_delay(delay)


func _split(panel: Node2D, at: Vector2, angle: float) -> void:
	for hand: float in [-1.0, 1.0]:
		var piece: Sprite2D = ThingMotion.part(
			panel, &"sprite.world.sliver", at + Vector2(8 * hand, 0)
		)
		piece.rotation = angle
		piece.flip_h = hand > 0
		var fall: Tween = piece.create_tween().set_parallel()
		fall.tween_property(piece, "rotation", angle - hand * 1.3, 0.23)
		fall.tween_property(piece, "position", at + Vector2(14 * hand, 8), 0.23)
		fall.tween_property(piece, "modulate:a", 0.0, 0.08).set_delay(0.15)
		fall.chain().tween_callback(piece.queue_free)
