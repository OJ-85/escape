extends GutTest
## What the benchmark counts, and the page it writes.

const FOLDER: String = "user://test_benchmark"


func after_each() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


func _meter() -> BenchmarkMeter:
	var meter: BenchmarkMeter = BenchmarkMeter.new()
	for index: int in 100:
		meter.frames.append(30.0 if index == 50 else (18.0 if index < 5 else 4.0))
	return meter


func test_slow_frames_are_counted() -> void:
	var result: Dictionary[String, float] = _meter().result()
	assert_eq(result["middle_ms"], 4.0)
	assert_eq(result["worst_ms"], 30.0)
	assert_eq(result["slowest_1_ms"], 18.0)
	assert_eq(result["late_percent"], 6.0)
	assert_eq(result["long_frames"], 1.0)


func test_a_meter_without_frames_gives_zeros() -> void:
	assert_eq(BenchmarkMeter.new().result()["worst_ms"], 0.0)


func test_the_report_is_written_as_page_and_data() -> void:
	var report: BenchmarkReport = BenchmarkReport.new()
	report.describe_machine(get_window())
	report.parts["stacks, walk by day"] = _meter().result()
	var path: String = report.write(FOLDER)
	assert_string_contains(FileAccess.get_file_as_string(path), "stacks, walk by day")
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(path.get_basename() + ".json")
	)
	assert_eq(data["parts"]["stacks, walk by day"]["worst_ms"], 30.0)
	assert_gt(data["speed_ms"] as float, 0.0)
