extends Label
## Overlay `state`: clock, flow, seed and frame rate.


func _process(_delta: float) -> void:
	var lines: PackedStringArray = [
		"%d fps" % Engine.get_frames_per_second(),
		Debug.execute("time"),
		"flow: %s" % GameFlow.STATE_NAMES[GameFlow.state],
		"seed: %d" % Rng.run_seed,
		"nodes: %d" % get_tree().get_node_count(),
	]
	text = "\n".join(lines)
