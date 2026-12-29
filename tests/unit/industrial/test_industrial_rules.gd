extends GutTest
## The rules of the machines, without a world: valves and wiring, gas, and the load of a crane.

const STEP: float = 0.1

var _tuning: TuningTable = Content.tuning(&"industrial")


func after_each() -> void:
	_tuning.clear_overrides()


# --- Power and valves


func _plant() -> IndustrialPlant:
	var plant: IndustrialPlant = IndustrialPlant.new(2)
	plant.declare_circuit(&"lamps", true)
	plant.declare_circuit(&"crane", false)
	plant.declare_circuit(&"doors", false)
	plant.declare_valve(&"main", true)
	return plant


func test_power_is_routed_and_not_added() -> void:
	var plant: IndustrialPlant = _plant()
	assert_eq(plant.throw(&"crane"), IndustrialPlant.Throw.ON)
	assert_eq(plant.live_count(), 2, "it carries two")
	assert_eq(plant.throw(&"doors"), IndustrialPlant.Throw.TRIPPED)
	assert_eq(plant.live_count(), 0, "one too many turns everything off")
	assert_eq(plant.throw(&"doors"), IndustrialPlant.Throw.ON, "and it can be used again")


func test_switching_off_makes_room() -> void:
	var plant: IndustrialPlant = _plant()
	plant.throw(&"crane")
	assert_eq(plant.throw(&"lamps"), IndustrialPlant.Throw.OFF)
	assert_eq(plant.throw(&"doors"), IndustrialPlant.Throw.ON)
	assert_true(plant.is_live(&"crane"))
	assert_false(plant.is_live(&"lamps"))


func test_the_map_does_not_undo_what_the_player_did() -> void:
	var plant: IndustrialPlant = _plant()
	assert_false(plant.turn(&"main"))
	plant.throw(&"lamps")
	plant.declare_valve(&"main", true)
	plant.declare_circuit(&"lamps", true)
	assert_false(plant.is_open(&"main"))
	assert_false(plant.is_live(&"lamps"))


func test_a_plant_survives_a_save_file() -> void:
	var plant: IndustrialPlant = _plant()
	plant.turn(&"main")
	plant.throw(&"crane")
	var text: String = JSON.stringify(plant.save_state())
	var other: IndustrialPlant = IndustrialPlant.new(2)
	other.load_state(JSON.parse_string(text) as Dictionary)
	assert_false(other.is_open(&"main"))
	assert_true(other.is_live(&"crane"))
	assert_eq(other.live_count(), 2)


# --- Gas


func test_gas_needs_time_before_it_burns() -> void:
	var pocket: IndustrialGasPocket = IndustrialGasPocket.new()
	pocket.advance(STEP, true)
	assert_eq(pocket.burn(), 0.0, "too thin")
	assert_gt(pocket.fill, 0.0, "and it is still there")
	pocket.advance(_tuning.number("gas.fill_seconds"), true)
	assert_eq(pocket.fill, 1.0)
	assert_eq(pocket.burn(), 1.0)
	assert_false(pocket.can_burn(), "it burns once")


func test_a_closed_valve_lets_the_air_clear() -> void:
	var pocket: IndustrialGasPocket = IndustrialGasPocket.new()
	pocket.fill = 1.0
	assert_true(pocket.is_choking())
	pocket.advance(_tuning.number("gas.clear_seconds") * 0.7, false)
	assert_false(pocket.is_choking())
	assert_false(pocket.can_burn())
	pocket.advance(_tuning.number("gas.clear_seconds"), false)
	assert_eq(pocket.fill, 0.0)


func test_gas_can_be_seen_and_felt_no_later_than_it_burns_well() -> void:
	# Fair means that nobody walks into a full blast without a warning.
	assert_lte(_tuning.number("gas.chokes_from"), 0.6)
	assert_gt(_tuning.number("gas.burns_from"), 0.3)


# --- The crane


func test_the_load_travels_only_with_power() -> void:
	var cycle: IndustrialCraneCycle = IndustrialCraneCycle.new(11.0)
	cycle.advance(1.0, false)
	assert_eq(cycle.place, 0.0)
	cycle.advance(1.0, true)
	assert_almost_eq(cycle.place, _tuning.number("crane.travel_mps") / 11.0, 0.001)
	for _step: int in 200:
		cycle.advance(STEP, true)
		assert_between(cycle.place, 0.0, 1.0)


func test_the_load_falls_after_a_warning_and_needs_power_to_rise() -> void:
	var cycle: IndustrialCraneCycle = IndustrialCraneCycle.new(10.0)
	assert_true(cycle.release())
	assert_false(cycle.release(), "it is falling already")
	var warning: float = _tuning.number("crane.warning_seconds")
	assert_gt(warning, 0.8, "enough time to step aside")
	assert_eq(cycle.advance(warning * 0.5, false), IndustrialCraneCycle.News.NONE)
	assert_between(cycle.height(), 0.5, 0.99, "it slips slowly at first")
	assert_eq(cycle.advance(warning, false), IndustrialCraneCycle.News.LANDED)
	assert_eq(cycle.height(), 0.0)
	assert_eq(cycle.advance(100.0, false), IndustrialCraneCycle.News.NONE, "no power, no lift")
	assert_eq(cycle.advance(100.0, true), IndustrialCraneCycle.News.LIFTED)
	cycle.advance(100.0, true)
	assert_eq(cycle.phase, IndustrialCraneCycle.Phase.TRAVEL)
	assert_eq(cycle.height(), 1.0)


func test_a_bad_brake_lets_go_by_itself_but_only_while_it_runs() -> void:
	var cycle: IndustrialCraneCycle = IndustrialCraneCycle.new(10.0, 5.0)
	cycle.advance(60.0, false)
	assert_eq(cycle.phase, IndustrialCraneCycle.Phase.TRAVEL)
	cycle.advance(5.1, true)
	assert_eq(cycle.phase, IndustrialCraneCycle.Phase.WARNING)
