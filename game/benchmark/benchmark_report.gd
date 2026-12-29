class_name BenchmarkReport
extends RefCounted
## What the benchmark found, as a page to read and as data to compare.

const COLUMNS: Array[Array] = [
	["middle_ms", "middle"],
	["slowest_5_ms", "slow 5%"],
	["slowest_1_ms", "slow 1%"],
	["worst_ms", "worst"],
	["late_percent", "late %"],
	["long_frames", "jerks"],
	["graphics_ms", "graphics"],
	["draw_calls", "draws"],
	["memory_mb", "MB"],
]
const NAME_WIDTH: int = 34
const WIDTH: int = 9

var parts: Dictionary[String, Dictionary] = {}
var machine: Dictionary[String, String] = {}
var speed_ms: float = 0.0


func describe_machine(window: Window) -> void:
	var memory: int = OS.get_memory_info()["physical"]
	machine = {
		"build": "development" if OS.is_debug_build() else "release",
		"system": "%s %s" % [OS.get_name(), OS.get_version()],
		"processor": "%s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()],
		"memory": "%d GB" % roundi(memory / 1073741824.0),
		"graphics": RenderingServer.get_video_adapter_name(),
		"driver": RenderingServer.get_video_adapter_api_version(),
		"window": "%d x %d" % [window.size.x, window.size.y],
	}
	speed_ms = _speed()


func text() -> String:
	var lines: PackedStringArray = ["Escape benchmark", ""]
	for key: String in machine:
		lines.append("%-10s %s" % [key, machine[key]])
	lines.append("")
	lines.append("Times are milliseconds for one frame. 60 frames per second needs 16.7 or less.")
	lines.append("late = share of frames over 16.7, jerks = frames over 20.")
	lines.append("")
	var head: String = "".rpad(NAME_WIDTH)
	for column: Array in COLUMNS:
		head += str(column[1]).lpad(WIDTH)
	lines.append(head)
	for name: String in parts:
		var line: String = name.rpad(NAME_WIDTH)
		for column: Array in COLUMNS:
			line += String.num(parts[name].get(column[0], 0.0) as float, 1).lpad(WIDTH)
		lines.append(line)
	return "\n".join(lines) + "\n"


func data() -> Dictionary:
	return {"machine": machine, "speed_ms": speed_ms, "parts": parts}


## Writes both files and returns the path of the page, or "" when that failed.
func write(folder: String) -> String:
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ""
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-")
	var path: String = folder.path_join("benchmark_%s.txt" % stamp)
	for output: Array in [
		[path, text()], [path.get_basename() + ".json", JSON.stringify(data(), "\t")]
	]:
		var file: FileAccess = FileAccess.open(output[0] as String, FileAccess.WRITE)
		if file == null or not file.store_string(output[1] as String):
			return ""
	return path


## A fixed piece of work, so that results of a slow and a fast machine can be compared.
static func _speed() -> float:
	var best: float = INF
	for _round: int in 5:
		var from: int = Time.get_ticks_usec()
		var _sum: float = 0.0
		for index: int in 100000:
			_sum += sqrt(float(index))
		best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
	return snappedf(best, 0.01)
