extends GutTest
## Heat, and what the hideout data promises.


func test_loud_noises_heat_far_more_than_quiet_ones() -> void:
	assert_eq(HideoutState.heat_of_noise(3.0), 0.0, "walking")
	var sprint: float = HideoutState.heat_of_noise(9.0)
	var shot: float = HideoutState.heat_of_noise(45.0)
	assert_gt(sprint, 0.0)
	assert_gt(shot, sprint * 50.0)


func test_heat_stays_in_range_and_reports_whole_steps() -> void:
	watch_signals(Events.hideout)
	var state: HideoutState = HideoutState.new(&"hideout.test")
	state.set_heat(0.4)
	assert_signal_not_emitted(Events.hideout, "heat_changed")
	state.set_heat(250.0)
	assert_eq(state.heat, HideoutState.HEAT_MAX)
	assert_signal_emitted_with_parameters(
		Events.hideout, "heat_changed", [&"hideout.test", HideoutState.HEAT_MAX]
	)
	state.set_heat(-5.0)
	assert_eq(state.heat, 0.0)


func test_a_full_tank_lasts_a_night_with_every_lamp_it_can_feed() -> void:
	var power: HideoutPower = HideoutPower.new()
	power.add_fuel(power.tank_l())
	power.connect_load(&"all", power.capacity_w())
	assert_gt(power.hours_left(), 7.0)
