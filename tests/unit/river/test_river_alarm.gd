extends GutTest
## The rules by which the shore hears an engine.

var alarm: RiverAlarm = null


func before_each() -> void:
	alarm = RiverAlarm.new(
		{
			"full_seconds": 6,
			"slow_calm_seconds": 12,
			"drift_calm_seconds": 6,
			"bump": 0.1,
			"over_at": 0.3
		}
	)


func test_a_short_burst_goes_unheard() -> void:
	alarm.step(BoatMotor.Gear.FULL, 1.0, 5.0)
	assert_false(alarm.is_raised)
	alarm.step(BoatMotor.Gear.SLOW, 1.0, 12.0)
	assert_eq(alarm.level, 0.0)


func test_full_ahead_rouses_the_shore_until_it_has_been_quiet() -> void:
	watch_signals(alarm)
	alarm.step(BoatMotor.Gear.FULL, 1.0, 7.0)
	assert_true(alarm.is_raised)
	assert_signal_emit_count(alarm, "raised", 1)
	alarm.step(BoatMotor.Gear.DRIFT, 1.0, 3.0)
	assert_true(alarm.is_raised, "it does not give up at once")
	alarm.step(BoatMotor.Gear.DRIFT, 1.0, 2.0)
	assert_false(alarm.is_raised)


func test_a_storm_drowns_out_part_of_it() -> void:
	alarm.step(BoatMotor.Gear.FULL, 0.5, 7.0)
	assert_false(alarm.is_raised)


func test_bumps_are_heard() -> void:
	for _bump: int in 11:
		alarm.bump(1.0)
	assert_true(alarm.is_raised)
