extends GutTest
## The first thing done after launching the game, each time in a new process.

const PROBE: String = "res://tests/scenario/worldmap/fresh_start_probe.tscn"
const FOLDER: String = "user://test_fresh_start"


func before_all() -> void:
	_empty_folder()


func after_all() -> void:
	_empty_folder()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


func _run(how: String) -> String:
	var output: Array = []
	var arguments: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path"]
	arguments.append_array([ProjectSettings.globalize_path("res://"), PROBE, "--", how])
	OS.execute(OS.get_executable_path(), arguments, output, true)
	return "\n".join(output)


func test_the_map_opens_in_a_new_run_and_after_continue() -> void:
	for how: String in ["new", "continue"]:
		var said: String = _run(how)
		assert_string_contains(said, "PROBE map_open=true explored=true", how)
