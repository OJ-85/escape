class_name PerformanceProbe
extends RefCounted
## Measures frames. Run Godot with `--fixed-fps 60`: it then never waits for the clock, so the
## time between two frames is the work in them.

const COLUMNS: Array[String] = [
	"frames", "median_ms", "p95_ms", "worst_ms", "nodes", "draw_calls", "memory_mb"
]

var _times: Array[float] = []
var _draw_calls: int = 0


func measure(tree: SceneTree, frames: int) -> void:
	_times.clear()
	_draw_calls = 0
	await tree.process_frame
	var last: int = Time.get_ticks_usec()
	for _frame: int in frames:
		await tree.process_frame
		var now: int = Time.get_ticks_usec()
		_times.append((now - last) / 1000.0)
		last = now
		var calls: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_draw_calls = maxi(_draw_calls, int(calls))
	_times.sort()


## The number to judge by, because other programs disturb the slowest frames.
func median_ms() -> float:
	return percentile(0.5)


func percentile(share: float) -> float:
	return 0.0 if _times.is_empty() else _times[floori((_times.size() - 1) * share)]


func values() -> Dictionary[String, float]:
	return {
		"frames": float(_times.size()),
		"median_ms": snappedf(median_ms(), 0.01),
		"p95_ms": snappedf(percentile(0.95), 0.01),
		"worst_ms": snappedf(percentile(1.0), 0.01),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"draw_calls": float(_draw_calls),
		"memory_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
	}


func summary() -> String:
	var parts: PackedStringArray = []
	var current: Dictionary[String, float] = values()
	for column: String in COLUMNS:
		parts.append("%s %s" % [column, current[column]])
	return ", ".join(parts)
