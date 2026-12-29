extends RefCounted
## Console commands of the example feature.


func _init() -> void:
	Debug.register(&"beacons", "beacons", "Switch every beacon", _switch_all)


func _switch_all(_words: PackedStringArray) -> String:
	var count: int = 0
	for node: Node in Debug.get_tree().get_nodes_in_group(Groups.ENTITY):
		if node is ExampleBeacon and (node as ExampleBeacon).switch():
			count += 1
	return "Switched %d beacons" % count
