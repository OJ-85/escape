extends GutTest
## When the Deep Choir sends its voices: once for every mark its health falls past.


func test_a_fall_past_a_mark_counts_once() -> void:
	assert_eq(DeepChoirBehaviour.marks_passed(1.0, 0.7, 2), 0)
	assert_eq(DeepChoirBehaviour.marks_passed(0.7, 0.6, 2), 1)
	assert_eq(DeepChoirBehaviour.marks_passed(0.6, 0.4, 2), 0)
	assert_eq(DeepChoirBehaviour.marks_passed(0.4, 0.3, 2), 1)


func test_one_great_blow_passes_them_all() -> void:
	assert_eq(DeepChoirBehaviour.marks_passed(1.0, 0.0, 2), 2)


func test_landing_on_a_mark_passes_it() -> void:
	assert_eq(DeepChoirBehaviour.marks_passed(0.6, 0.5, 1), 1)
	assert_eq(DeepChoirBehaviour.marks_passed(0.5, 0.4, 1), 0)
