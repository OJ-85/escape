extends GutTest
## Noticing a crash, and finding its log.

const MARKER: String = "user://test_running"
const FOLDER: String = "user://test_logs"


func after_each() -> void:
	DirAccess.remove_absolute(MARKER)
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))
		DirAccess.remove_absolute(FOLDER)


func _start() -> CrashWatch:
	var watch: CrashWatch = CrashWatch.new()
	add_child_autofree(watch)
	watch.begin(MARKER)
	return watch


func test_a_crash_is_noticed_and_a_normal_end_is_not() -> void:
	var first: CrashWatch = _start()
	assert_false(first.has_crashed)
	first.end()
	var second: CrashWatch = _start()
	assert_false(second.has_crashed, "it ended by itself")
	# No end this time.
	second.marker = ""
	assert_true(_start().has_crashed)


func test_tests_and_developers_are_not_watched() -> void:
	assert_eq(CrashWatch.current().marker, "")


func test_the_previous_log_is_the_newest_but_this_one() -> void:
	assert_eq(GameLogs.previous(FOLDER), "", "no folder")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in [
		"godot2026-12-29T10.00.00.log", "godot2026-12-30T10.00.00.log", "godot.log"
	]:
		FileAccess.open(FOLDER.path_join(file), FileAccess.WRITE).store_string("x")
	assert_eq(GameLogs.previous(FOLDER), "godot2026-12-30T10.00.00.log")


func test_the_details_name_no_person_and_no_path() -> void:
	var details: String = GameLogs.details()
	assert_string_contains(details, "Graphics:")
	assert_false(details.contains(OS.get_user_data_dir()))
