extends GutTest
## The sun, the moon and the lamps that take over from them.

const LEVEL_GROUND_TOLERANCE: float = 0.002

var _sun: SkySun = null


func before_each() -> void:
	GameClock.reset()
	GameClock.running = false
	_sun = SkySun.new()
	add_child_autofree(_sun)


func after_each() -> void:
	GameClock.reset()


func _stand_at(hour: float, clear: float = 1.0) -> Color:
	GameClock.set_time(1, hour)
	return _sun.take_from(Color(0.8, 0.7, 0.6), clear)


## The engine's sum for ground that faces straight up.
func _on_level_ground() -> Color:
	var upright: float = _sun.height / Vector2(1.0 - _sun.height, _sun.height).length()
	return _sun.color * _sun.energy * upright


func test_level_ground_is_as_bright_as_the_sky_says() -> void:
	for hour: float in [8.0, 12.0, 17.0, 21.5, 1.0]:
		var together: Color = _stand_at(hour) + _on_level_ground()
		assert_almost_eq(together.r, 0.8, LEVEL_GROUND_TOLERANCE, "red at %s" % hour)
		assert_almost_eq(together.b, 0.6, LEVEL_GROUND_TOLERANCE, "blue at %s" % hour)


func test_the_light_moves_through_the_day() -> void:
	_stand_at(8.0)
	var morning: Vector2 = _sun.falls
	var long: float = _sun.shadow_length
	_stand_at(14.0)
	var short: float = _sun.shadow_length
	_stand_at(20.0)
	assert_lt(morning.x, -0.5, "from the right in the morning")
	assert_gt(_sun.falls.x, 0.5, "from the left in the evening")
	assert_gt(long, short * 1.5, "short shadows around noon")
	assert_gt(_sun.shadow_length, short * 1.5, "and long ones again before dusk")


func test_there_is_no_jump_when_the_moon_takes_over() -> void:
	var sets: float = Content.tuning(&"senses").number("sky.sets")
	_stand_at(sets - 0.02)
	assert_lt(_sun.share, 0.01)
	_stand_at(sets + 0.02)
	assert_lt(_sun.share, 0.01)


func test_fog_hides_the_sun() -> void:
	assert_eq(_stand_at(12.0, 0.0), Color(0.8, 0.7, 0.6))
	assert_false(_sun.enabled)


func test_a_shadow_reaches_from_the_block_along_the_light() -> void:
	var hull: PackedVector2Array = SkyShadows.hull_of(Rect2(0, 0, 10, 10), Vector2(20, 5))
	assert_true(Geometry2D.is_point_in_polygon(Vector2(25, 10), hull), "behind the block")
	assert_false(Geometry2D.is_point_in_polygon(Vector2(-5, 5), hull), "in front of it")
	assert_false(Geometry2D.is_point_in_polygon(Vector2(2, 14), hull), "beside it")


func test_lamps_come_on_one_by_one() -> void:
	assert_false(MapLight.burns_at(13.0, 0.0), "not at noon")
	assert_true(MapLight.burns_at(21.5, 0.0), "the first at dusk")
	assert_false(MapLight.burns_at(21.5, 1.0), "the last still waits")
	for turn: float in [0.0, 0.5, 1.0]:
		assert_true(MapLight.burns_at(1.0, turn), "all at night")
		assert_false(MapLight.burns_at(7.5, turn), "none in the morning")


func test_the_night_is_drawn_lighter_than_it_counts() -> void:
	var drawn: float = AmbientLight.sky(&"night", 0.5).get_luminance()
	var counts: float = AmbientLight.sky_exposure(&"night", 0.5)
	assert_gt(drawn, counts * 1.5)
	assert_lt(counts, Content.tuning(&"senses").number("sight.exposure_dark"))
