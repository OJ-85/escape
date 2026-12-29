class_name SandboxIndex
extends RefCounted
## Finds sandbox scenes: every scene in game/<feature>/sandbox/.

const ROOT: String = "res://game"


## Names such as "example_feature/beacons", with the scene path of each.
static func all() -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	for feature: String in ResourceLoader.list_directory(ROOT):
		if not feature.ends_with("/"):
			continue
		var folder: String = ROOT.path_join(feature).path_join("sandbox")
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in ResourceLoader.list_directory(folder):
			if file.get_extension() == "tscn":
				result[feature + file.get_basename()] = folder.path_join(file)
	return result


## Accepts "feature/scene", or just "feature" for its first scene. Empty when not found.
static func find(sandbox: String) -> String:
	var known: Dictionary[String, String] = all()
	if known.has(sandbox):
		return known[sandbox]
	for key: String in known:
		if key.begins_with(sandbox + "/"):
			return known[key]
	return ""
