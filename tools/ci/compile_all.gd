extends Node
## Loads every script and scene in the project, so parse errors and warnings show up in the log.

const ROOTS: Array[String] = ["res://game", "res://tools", "res://tests"]

var _failures: int = 0
var _count: int = 0


func _ready() -> void:
	for root: String in ROOTS:
		_load_folder(root)
	print("Loaded %d files, %d failed" % [_count, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _load_folder(folder: String) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn", "tres", "gdshader"]:
			_count += 1
			if load(folder.path_join(file)) == null:
				_failures += 1
				printerr("ERROR: could not load ", folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		if not sub.begins_with("."):
			_load_folder(folder.path_join(sub))
