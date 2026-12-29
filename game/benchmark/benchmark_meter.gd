class_name BenchmarkMeter
extends RefCounted
## Times every frame of one part of the benchmark.

const SMOOTH_MS: float = 1000.0 / 60.0
## Longer than this is a jerk that players notice.
const LONG_MS: float = 20.0

var frames: PackedFloat32Array = []
var gpu: PackedFloat32Array = []
var draw_calls: int = 0
var nodes: int = 0
var video_mb: float = 0.0
var _last: int = 0


func start() -> void:
	_last = Time.get_ticks_usec()


## Call at the start of every frame after `start`.
func tick(view: RID) -> void:
	var now: int = Time.get_ticks_usec()
	frames.append((now - _last) / 1000.0)
	_last = now
	gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	draw_calls = maxi(
		draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	)
	nodes = maxi(nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	var video: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	video_mb = maxf(video_mb, video)


static func at(values: PackedFloat32Array, share: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return snappedf(sorted[floori((sorted.size() - 1) * share)], 0.01)


func result() -> Dictionary[String, float]:
	var late: int = 0
	var long: int = 0
	for ms: float in frames:
		late += 1 if ms > SMOOTH_MS else 0
		long += 1 if ms > LONG_MS else 0
	return {
		"frames": float(frames.size()),
		"middle_ms": at(frames, 0.5),
		"slowest_5_ms": at(frames, 0.95),
		"slowest_1_ms": at(frames, 0.99),
		"worst_ms": at(frames, 1.0),
		"late_percent": snappedf(100.0 * late / maxi(frames.size(), 1), 0.1),
		"long_frames": float(long),
		"graphics_ms": at(gpu, 0.5),
		"draw_calls": float(draw_calls),
		"nodes": float(nodes),
		"video_mb": snappedf(video_mb, 0.1),
		"memory_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
	}
