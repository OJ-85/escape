extends GutTest
## The arithmetic of being noticed.

var _def: EnemyDef = null


func before_each() -> void:
	_def = EnemyDef.new()
	_def.sight_range_m = 10.0
	_def.dark_sight_share = 0.2
	_def.notice_seconds = 1.0


func test_reach_grows_with_visibility() -> void:
	assert_almost_eq(StealthSense.reach_m(_def, 0.0), 2.0, 0.001)
	assert_almost_eq(StealthSense.reach_m(_def, 1.0), 10.0, 0.001)


func test_nobody_is_noticed_beyond_the_reach() -> void:
	assert_eq(StealthSense.rate(_def, 5.0, 0.1), 0.0)
	assert_eq(StealthSense.seconds_to_notice(_def, 5.0, 0.1), INF)
	assert_gt(StealthSense.rate(_def, 5.0, 0.8), 0.0)


func test_distance_and_darkness_both_buy_time() -> void:
	var near: float = StealthSense.seconds_to_notice(_def, 1.5, 1.0)
	assert_gt(StealthSense.seconds_to_notice(_def, 8.0, 1.0), near)
	assert_gt(StealthSense.seconds_to_notice(_def, 1.5, 0.2), near)
	assert_gte(near, _def.notice_seconds, "stealth never makes the player easier to notice")


func test_every_lure_is_a_noise() -> void:
	for id: String in Content.tuning(&"stealth").table("distraction.noises"):
		assert_not_null(Content.noises.get_def(StringName(id)), id)
