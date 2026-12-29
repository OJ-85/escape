extends SceneTree
## Checks that the compiled locations in an exported pack still hold their tiles.

const ROOT: String = "res://content/locations"


func _init() -> void:
	var checked: int = 0
	for region: String in DirAccess.get_directories_at(ROOT):
		for file: String in ResourceLoader.list_directory(ROOT.path_join(region)):
			if file.get_extension() != "tscn":
				continue
			var path: String = ROOT.path_join(region).path_join(file)
			var location: Node = (load(path) as PackedScene).instantiate()
			if not _has_tiles(location):
				push_error("%s has no tiles in this pack" % path)
			checked += 1
			location.free()
	if checked == 0:
		push_error("No compiled locations in this pack")
	print("PACK OK, %d locations" % checked)
	quit()


func _has_tiles(location: Node) -> bool:
	for part: Resource in location.get(&"parts") as Array:
		if not (part.get(&"ground") as PackedStringArray).is_empty():
			return true
	return false
