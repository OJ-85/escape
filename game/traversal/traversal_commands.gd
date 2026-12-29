extends RefCounted
## Console commands of the traversal feature.


func _init() -> void:
	Debug.register(&"longjump", "longjump", "Toggle the 5.5 metre jump", _long_jump)
	Debug.register(&"flow", "flow [points]", "Show Flow, or add points", _flow)


func _traversal() -> TraversalComponent:
	var player: Node = Debug.get_tree().get_first_node_in_group(Groups.PLAYER)
	return TraversalComponent.of(player) if player != null else null


func _long_jump(_words: PackedStringArray) -> String:
	var traversal: TraversalComponent = _traversal()
	if traversal == null:
		return "There is no player"
	traversal.has_long_jump = not traversal.has_long_jump
	return "Jumps reach %.1f m" % traversal.max_gap_m()


func _flow(words: PackedStringArray) -> String:
	var traversal: TraversalComponent = _traversal()
	if traversal == null:
		return "There is no player"
	if not words.is_empty() and words[0].is_valid_int():
		for _point: int in words[0].to_int():
			traversal.flow.add([TraversalMove.VAULT, TraversalMove.CLIMB][_point % 2])
	return "Flow: %.1f points, tier %d" % [traversal.flow.points, traversal.flow.tier]
