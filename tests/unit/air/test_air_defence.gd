extends GutTest
## The rules of the night at Tanner Field.

var night: AirDefence = null


func before_each() -> void:
	night = _make(1, RunMode.STANDARD)
	watch_signals(night)


func after_each() -> void:
	Content.tuning(&"air").clear_overrides()


func _make(number: int, mode: StringName) -> AirDefence:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = number
	return AirDefence.new(random, mode)


## Lets time pass, and puts the power back whenever it fails if `mends`.
func _wait_for(seconds: float, mends: bool = true, is_near: bool = true) -> void:
	for _step: int in roundi(seconds * 10.0):
		night.advance(0.1, is_near, false)
		if mends:
			night.restart_power()


func test_the_night_runs_from_work_to_ready() -> void:
	_wait_for(269.0)
	assert_eq(night.phase, AirDefence.Phase.WORK)
	assert_signal_emit_count(night, "power_failed", 3)
	assert_signal_emit_count(night, "half_done", 1)
	_wait_for(2.0)
	assert_eq(night.phase, AirDefence.Phase.SPOOL)
	assert_signal_emitted(night, "spooling")
	_wait_for(25.0)
	assert_eq(night.phase, AirDefence.Phase.READY)
	assert_signal_emit_count(night, "ready_to_fly", 1)


func test_nothing_gets_done_in_the_dark_or_alone() -> void:
	_wait_for(120.0, false)
	assert_false(night.has_power)
	var before: float = night.worked
	_wait_for(30.0, false)
	assert_eq(night.worked, before)
	night.restart_power()
	var sent: int = night.waves_sent
	_wait_for(40.0, true, false)
	assert_eq(night.worked, before)
	assert_gt(night.waves_sent, sent, "but the dark goes on")


func test_an_engineer_makes_it_faster() -> void:
	night.advance(10.0, true, true)
	assert_almost_eq(night.worked, 12.5, 0.001)


func test_the_hull_is_patched_and_lost() -> void:
	assert_false(night.can_patch())
	night.damage(200.0)
	night.patch()
	assert_eq(night.hull, 410.0)
	night.patch()
	assert_eq(night.hull, 500.0)
	night.damage(600.0)
	assert_eq(night.phase, AirDefence.Phase.LOST)
	assert_signal_emit_count(night, "lost", 1)
	night.damage(10.0)
	assert_false(night.can_patch())
	assert_signal_emit_count(night, "lost", 1)


func test_waves_keep_to_their_budget_and_get_worse() -> void:
	var early: Array[StringName] = night.make_wave(0, 6.0)
	assert_eq(early.size(), 6, "only husks at first")
	for number: int in 20:
		var wave: Array[StringName] = night.make_wave(8, 9.0)
		assert_between(wave.size(), 1, 9)
	assert_gt(night.budget_of(6), night.budget_of(0))
	assert_lt(_make(1, &"story").budget_of(3), _make(1, &"harsh").budget_of(3))


## Measured with a bot: with more than this it lost nearly every night (BAL-8).
func test_a_whole_night_is_hard_but_can_be_won() -> void:
	assert_between(_whole_night(&"standard"), 18.0, 26.0)
	assert_between(_whole_night(&"harsh"), 26.0, 33.0)
	assert_eq(_whole_night(&"one_life"), _whole_night(&"standard"))


func _whole_night(mode: StringName) -> float:
	var tuning: TuningTable = Content.tuning(&"air")
	var time: float = tuning.number("defence.work_seconds") - tuning.number("defence.wave.first_s")
	var other: AirDefence = _make(1, mode)
	var sum: float = 0.0
	for index: int in ceili(time / tuning.number("defence.wave.every_s")):
		sum += other.budget_of(index)
	return sum


func test_a_saved_night_goes_on_where_it_was() -> void:
	_wait_for(100.0)
	night.damage(50.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(night.save_state()))
	var other: AirDefence = _make(9, RunMode.STANDARD)
	other.load_state(saved)
	assert_almost_eq(other.worked, night.worked, 0.001)
	assert_eq(other.hull, 450.0)
	assert_eq(other.waves_sent, night.waves_sent)
	assert_eq(other.save_state().size(), night.save_state().size())
