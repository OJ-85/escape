extends RefCounted
## Console commands of the world feature.


func _init() -> void:
	Debug.register(&"chunks", "chunks", "Show which map chunks are loaded", _chunks)
	Debug.register(&"level", "level <below|street|roof>", "Move the player to a level", _level)


func _chunks(_words: PackedStringArray) -> String:
	var streamer: WorldStreamer = WorldStreamer.current(Debug.get_tree())
	if streamer == null:
		return "No world is open"
	var ready: int = 0
	for chunk: MapChunk in streamer.chunks():
		ready += 1 if chunk.is_built else 0
	return (
		"%d chunks loaded, %d in progress, %.1f ms last frame"
		% [ready, streamer.chunks().size() - ready, streamer.last_build_ms]
	)


func _level(words: PackedStringArray) -> String:
	var tree: SceneTree = Debug.get_tree()
	var player: Node2D = tree.get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null or words.is_empty() or not StringName(words[0]) in Layers.LEVEL_NAMES:
		return "Usage: level <below|street|roof>, with a player in the world"
	WorldRoot.current(tree).change_level(player, Layers.level_from_name(StringName(words[0])))
	return "Moved to %s" % words[0]
