extends GutTest
## The rules of a den that need no world: unrest, breakers, and what is remembered.


func test_careful_steps_never_wake_the_pack() -> void:
	var unrest: DenUnrest = DenUnrest.new()
	for _step: int in 500:
		assert_false(unrest.add_noise(3.0))
	assert_eq(unrest.value, 0.0)


func test_one_shot_wakes_them_and_they_settle_in_time() -> void:
	var unrest: DenUnrest = DenUnrest.new()
	assert_true(unrest.add_noise(45.0))
	assert_false(unrest.add_noise(45.0), "it is announced once")
	unrest.settle(10.0)
	assert_true(unrest.is_awake, "they do not fall asleep at once")
	unrest.settle(100.0)
	assert_false(unrest.is_awake)
	assert_true(unrest.add_noise(45.0), "and can be woken again")


func test_silence_makes_up_for_a_mistake() -> void:
	var unrest: DenUnrest = DenUnrest.new()
	unrest.add_noise(9.0)
	assert_gt(unrest.value, 0.0)
	unrest.settle(10.0)
	assert_eq(unrest.value, 0.0)


func test_the_panel_names_the_mood() -> void:
	GameClock.set_time(1, 12.0)
	var unrest: DenUnrest = DenUnrest.new()
	assert_eq(DenPanel.mood(unrest), &"asleep")
	unrest.add(60.0)
	assert_eq(DenPanel.mood(unrest), &"stirring")
	unrest.add(60.0)
	assert_eq(DenPanel.mood(unrest), &"awake")
	GameClock.set_time(1, 23.5)
	assert_eq(DenPanel.mood(DenUnrest.new()), &"awake", "nobody sleeps at night")
	GameClock.reset()


func test_a_breaker_lights_trips_and_rests() -> void:
	var power: DenPower = DenPower.new()
	var tuning: TuningTable = Content.tuning(&"dens")
	watch_signals(DenEvents.bus())
	assert_true(power.throw(&"a"))
	assert_false(power.throw(&"a"), "it is lit already")
	assert_true(power.is_live(&"a"))
	assert_true(power.is_ready(&"b"), "each circuit is its own")
	power.advance(tuning.number("breaker.lit_seconds") + 0.1)
	assert_false(power.is_live(&"a"))
	assert_false(power.is_ready(&"a"), "hot")
	power.advance(tuning.number("breaker.rest_seconds") + 0.1)
	assert_true(power.is_ready(&"a"))
	assert_signal_emit_count(DenEvents.bus(), "circuit_changed", 2)


func test_in_a_cleared_den_the_light_stays() -> void:
	var power: DenPower = DenPower.new()
	power.is_steady = true
	power.throw(&"a")
	power.advance(1000.0)
	assert_true(power.is_live(&"a"))


func test_a_den_is_remembered() -> void:
	var state: DenState = DenState.new()
	state.is_visited = true
	state.is_broken = true
	var again: DenState = DenState.new()
	again.load_state(state.save_state())
	assert_true(again.is_visited)
	assert_true(again.is_broken)
	assert_false(again.is_cleared)


func test_a_rebuilt_den_does_not_ask_for_its_heart_twice() -> void:
	var den: DenDef = Content.registry(&"dens").get_def(&"den.millrace.clinic") as DenDef
	var state: DenState = DenState.new()
	state.is_broken = true
	state.is_drained = true
	state.opened.append(&"hatch")
	state.visit(den)
	assert_false(state.is_cleared, "the same map as before: somebody is still awake")
	assert_true(state.is_drained)
	state.map = "den_clinic"
	state.visit(den)
	assert_true(state.is_cleared)
	assert_false(state.is_drained)
	assert_eq(state.map, den.map)
	var again: DenState = DenState.new()
	again.load_state(state.save_state())
	assert_eq(again.opened, [&"hatch"] as Array[StringName])


func test_every_den_has_a_map_and_a_way_out() -> void:
	for def: DenDef in Content.registry(&"dens").all():
		var location: MapLocation = def.load_map().instantiate() as MapLocation
		assert_eq(location.location_id.get_slice(".", 1), def.id.get_slice(".", 1), "same region")
		assert_eq(DenDef.below(def.shell), def)
		location.free()
	assert_null(DenDef.below(&"location.nowhere.at_all"))
