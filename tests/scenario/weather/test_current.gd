extends ScenarioTest


func test_river_water_follows_the_boat_current() -> void:
	await open_sandbox("river/blackout")
	await seconds(.25)
	var weather := WeatherSystem.current(get_tree())
	var run := RiverRun.current(get_tree())
	var start := weather._river_shift
	var current := run.boat.current / Units.PER_METRE
	assert_gt(current.x, 0.0)
	await wait_physics_frames(30)
	var drift := weather._river_shift - start
	assert_almost_eq(drift.x, current.x * .5, .02)
	assert_almost_eq(drift.y, 0., .01)


func test_the_backwater_stays_still() -> void:
	await open_sandbox("river/trial")
	await seconds(.5)
	assert_true(RiverRun.current(get_tree()).is_harmless())
	assert_eq(WeatherSystem.current(get_tree())._river_shift, Vector2.ZERO)
