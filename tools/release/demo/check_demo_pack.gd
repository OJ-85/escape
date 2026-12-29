extends SceneTree
## Checks in an exported demo pack that the first region is whole and that no other is there.

const LOCATIONS: String = "res://content/locations"
const REGIONS: String = "res://content/regions"
const FIRST: String = "millrace"


func _init() -> void:
	var problems: PackedStringArray = []
	for file: String in DirAccess.get_files_at(REGIONS):
		if file != FIRST + ".json":
			problems.append("the region file %s" % file)
	for folder: String in DirAccess.get_directories_at(LOCATIONS):
		if folder != FIRST and not folder.begins_with("_"):
			problems.append("the locations of %s" % folder)
	if DirAccess.dir_exists_absolute("res://tools"):
		problems.append("the tools")
	var places: int = 0
	for file: String in ResourceLoader.list_directory(LOCATIONS.path_join(FIRST)):
		if file.get_extension() == "tscn":
			places += 1
	if places == 0:
		push_error("No locations of the first region in this pack")
	elif not problems.is_empty():
		push_error("Does not belong in the demo: %s" % ", ".join(problems))
	else:
		print("DEMO PACK OK, %d locations" % places)
	quit()
