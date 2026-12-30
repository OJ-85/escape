extends GutTest
## The runs that are over.

const Made: GDScript = preload("res://game/replay/sandbox/replay.gd")
const PATH: String = "user://test_runs.save"

var _archive: ReplayArchive = null


func before_each() -> void:
	SaveFile.delete(PATH)
	_archive = ReplayArchive.new()
	_archive.path = PATH


func after_each() -> void:
	SaveFile.delete(PATH)


func _add(ending: StringName, day: int, mode: StringName, plus: int = 0) -> void:
	_archive.add(Made.made_up(ending, day, mode, plus) as ReplayRun)


func test_everything_is_there_after_a_restart() -> void:
	_add(&"under", 24, &"harsh", 1)
	var before: Dictionary = _archive.runs()[0].to_dict()
	_archive.load_file()
	assert_eq(_archive.runs().size(), 1)
	assert_eq(JSON.stringify(_archive.runs()[0].to_dict()), JSON.stringify(before))
	assert_eq(_archive.runs()[0].code(), ReplayCode.text_of(3141592653, &"harsh", false))


func test_it_keeps_the_best_of_each_way_and_mode() -> void:
	_add(&"under", 31, &"standard")
	_add(&"under", 24, &"standard", 2)
	_add(&"under", 38, &"standard")
	_archive.load_file()
	assert_eq(_archive.times(&"under", &"standard"), 3)
	assert_eq(_archive.best_day(&"under", &"standard"), 24)
	assert_eq(_archive.best_plus(&"under", &"standard"), 2)
	assert_eq(_archive.times(&"under", &"harsh"), 0)
	assert_eq(_archive.best_day(&"river", &"standard"), 0)


func test_only_escapes_can_be_carried_on_and_they_are_kept_longest() -> void:
	_add(&"under", 24, &"standard")
	for day: int in Content.tuning(&"replay").integer("archive.runs") + 3:
		_add(&"ash", 30 + day, &"standard")
	assert_eq(_archive.runs().size(), Content.tuning(&"replay").integer("archive.runs"))
	assert_eq(_archive.escapes().size(), 1)
	assert_eq(_archive.escapes()[0].ending, &"under")


func test_a_damaged_file_starts_over() -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("nonsense\n{}")
	file.close()
	_archive.load_file()
	assert_eq(_archive.runs().size(), 0)
	_add(&"under", 24, &"standard")
	_archive.load_file()
	assert_eq(_archive.runs().size(), 1)
