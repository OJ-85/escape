extends GutTest


func test_the_probe_measures_the_work_in_frames() -> void:
	var probe: PerformanceProbe = PerformanceProbe.new()
	var work: Callable = func() -> void: OS.delay_msec(4)
	get_tree().process_frame.connect(work)
	await probe.measure(get_tree(), 10)
	get_tree().process_frame.disconnect(work)
	assert_gte(probe.median_ms(), 4.0)
	assert_gte(probe.percentile(1.0), probe.median_ms())
	assert_eq(probe.values().keys(), Array(PerformanceProbe.COLUMNS, TYPE_STRING, &"", null))
