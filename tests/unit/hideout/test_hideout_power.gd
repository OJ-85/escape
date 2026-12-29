extends GutTest
## Fuel and load must follow the numbers in content/tuning/hideout.json.

var _tuning: TuningTable = Content.tuning(&"hideout")
var _power: HideoutPower = null


func before_each() -> void:
	_power = HideoutPower.new()


func after_each() -> void:
	_tuning.clear_overrides()


func test_fuel_use_follows_the_load_and_the_data_file() -> void:
	_power.add_fuel(10.0)
	_power.switch(true)
	_power.advance(60.0)
	var idle: float = _tuning.number("generator.idle_l_per_hour")
	assert_almost_eq(_power.fuel_l, 10.0 - idle, 0.001, "an hour without a load")
	assert_true(_power.connect_load(&"a", 500.0))
	_power.advance(120.0)
	var loaded: float = idle + 0.5 * _tuning.number("generator.l_per_kwh")
	assert_almost_eq(_power.fuel_l, 10.0 - idle - 2.0 * loaded, 0.001, "two hours with 500 W")
	assert_almost_eq(_power.hours_left(), _power.fuel_l / loaded, 0.001)


func test_one_long_step_burns_as_much_as_many_short_ones() -> void:
	var other: HideoutPower = HideoutPower.new()
	for power: HideoutPower in [_power, other]:
		power.add_fuel(8.0)
		power.connect_load(&"a", 250.0)
		power.switch(true)
	_power.advance(300.0)
	for _minute: int in 300:
		other.advance(1.0)
	assert_almost_eq(_power.fuel_l, other.fuel_l, 0.001)


func test_it_stops_when_the_tank_is_empty() -> void:
	watch_signals(_power)
	_power.add_fuel(1.0)
	_power.switch(true)
	assert_signal_emitted_with_parameters(_power, "changed", [true])
	_power.advance(_power.hours_left() * 60.0 + 1.0)
	assert_false(_power.is_on)
	assert_eq(_power.fuel_l, 0.0)
	assert_signal_emitted_with_parameters(_power, "changed", [false])
	_power.switch(true)
	assert_false(_power.is_on, "it does not start dry")


func test_it_refuses_more_than_it_can_carry() -> void:
	assert_true(_power.connect_load(&"a", _power.capacity_w()))
	assert_false(_power.connect_load(&"b", 1.0))
	assert_true(_power.connect_load(&"a", 100.0), "a load may change its size")
	assert_true(_power.connect_load(&"b", _power.capacity_w() - 100.0))
	_power.disconnect_load(&"a")
	assert_almost_eq(_power.load_w(), _power.capacity_w() - 100.0, 0.001)


func test_the_tank_does_not_overflow() -> void:
	assert_almost_eq(_power.add_fuel(_power.tank_l() + 3.0), 3.0, 0.001)


func test_a_power_cut_ends_by_itself_and_burns_nothing() -> void:
	_power.add_fuel(5.0)
	_power.connect_load(&"a", 100.0)
	_power.switch(true)
	_power.cut(30.0)
	assert_false(_power.feeds(&"a"))
	_power.advance(30.0)
	assert_true(_power.feeds(&"a"))
	assert_almost_eq(_power.fuel_l, 5.0, 0.001)


func test_its_state_survives_a_save() -> void:
	_power.add_fuel(5.0)
	_power.connect_load(&"a", 100.0)
	_power.switch(true)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_power.save_state()))
	var again: HideoutPower = HideoutPower.new()
	again.load_state(saved)
	assert_true(again.feeds(&"a"))
	assert_eq_deep(again.save_state(), _power.save_state())


func test_a_pulse_burns_a_little_fuel_and_holds_no_load() -> void:
	var power: HideoutPower = HideoutPower.new()
	assert_false(power.can_pulse(120.0), "it is off")
	power.add_fuel(5.0)
	power.switch(true)
	assert_true(power.can_pulse(120.0))
	power.pulse(120.0, 2.5)
	assert_almost_eq(power.fuel_l, 5.0 - 0.005, 0.0001)
	assert_eq(power.load_w(), 0.0)
	assert_true(power.connect_load(&"lamps", power.capacity_w()))
	assert_false(power.can_pulse(120.0), "nothing to spare")
