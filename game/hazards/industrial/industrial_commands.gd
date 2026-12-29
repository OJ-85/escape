extends RefCounted
## Console command of the industrial hazards.

const USAGE: String = "industrial [burn | drop]"


func _init() -> void:
	Debug.register(&"industrial", USAGE, "Burn the gas or drop the loads that are near", _run)


func _run(words: PackedStringArray) -> String:
	var tree: SceneTree = Debug.get_tree()
	var leaks: Array[Node] = tree.get_nodes_in_group(IndustrialLeak.GROUP)
	var cranes: Array[Node] = tree.get_nodes_in_group(IndustrialCrane.GROUP)
	match words[0] if not words.is_empty() else "":
		"burn":
			for leak: IndustrialLeak in leaks:
				leak.pocket.fill = 1.0
				leak.ignite()
		"drop":
			for crane: IndustrialCrane in cranes:
				crane.release()
	return "%d leaks and %d cranes are loaded" % [leaks.size(), cranes.size()]
