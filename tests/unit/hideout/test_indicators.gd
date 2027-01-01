extends GutTest


func test_a_cut_stops_the_engine_even_while_switched_on() -> void:
	var gauge := HideoutIndicators.new(HideoutIndicators.Kind.ENGINE)
	var picture := Sprite2D.new()
	var power := HideoutPower.new()
	power.add_fuel(power.tank_l() * .07)
	power.switch(true)
	gauge.engine(.05, power, picture)
	assert_true(gauge.running)
	assert_almost_eq(gauge.fuel, .07, .001)
	assert_ne(picture.position, Vector2.ZERO)
	assert_eq(gauge.position, picture.position)
	power.cut(5.)
	gauge.engine(.05, power, picture)
	assert_true(power.is_on)
	assert_false(gauge.running)
	assert_eq(picture.position, Vector2.ZERO)
	picture.free()
	gauge.free()


func test_a_cold_tube_reaches_full_brightness_and_cools_quickly() -> void:
	var tube := HideoutIndicators.new(HideoutIndicators.Kind.TUBE)
	tube.feed(.2, true)
	assert_between(tube.warmth, .3, .5)
	tube.feed(.4, true)
	assert_eq(tube.warmth, 1.)
	tube.feed(.2, false)
	assert_eq(tube.warmth, 0.)
	tube.free()


func test_reserve_matches_the_generator_with_no_load_and_during_a_cut() -> void:
	var panel := HideoutPanel.new()
	add_child_autofree(panel)
	var home := HideoutState.new(&"firehouse")
	home.power.add_fuel(home.power.tank_l() * .101)
	home.power.switch(true)
	panel._display(home)
	assert_true(panel._powered)
	assert_false(panel._reserve())
	home.power.fuel_l = home.power.tank_l() * HideoutIndicators.RESERVE
	panel._display(home)
	assert_true(panel._reserve())
	assert_eq(panel._load.value, 0.)
	home.power.cut(5.)
	panel._display(home)
	assert_false(panel._powered)
	assert_false(panel._reserve())
	assert_eq(panel._load.value, 0.)
	assert_almost_eq(panel._fuel.value, .1, .0001)
