extends GutTest
## The mark over a creature can be drawn at every fill.

const HALF_PX: float = 9.0


func test_every_fill_can_be_drawn() -> void:
	var broken: PackedStringArray = []
	for step: int in 2001:
		_check(step / 2000.0, broken)
	for nudge: float in [0.000001, 0.00001, 0.0001]:
		_check(0.5 + nudge, broken)
		_check(1.0 - nudge, broken)
	assert_eq(broken.size(), 0, ", ".join(broken.slice(0, 5)))


func test_the_fill_grows_from_nothing_to_the_whole_mark() -> void:
	assert_true(StealthMarks.filled(HALF_PX, 0.0).is_empty())
	assert_eq(StealthMarks.filled(HALF_PX, 0.5).size(), 3)
	assert_eq(StealthMarks.filled(HALF_PX, 1.0).size(), 4)


func _check(share: float, broken: PackedStringArray) -> void:
	var points: PackedVector2Array = StealthMarks.filled(HALF_PX, share)
	if not points.is_empty() and Geometry2D.triangulate_polygon(points).is_empty():
		broken.append(str(share))
