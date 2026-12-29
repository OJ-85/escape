extends GutTest
## Gaits, stamina and the dodge, without physics or input devices.

const DELTA: float = 1.0 / 60.0

var _tuning: TuningTable = Content.tuning(&"player")
var _meter: MeterComponent = null
var _modifiers: PlayerModifiers = null
var _stamina: PlayerStamina = null
var _motor: PlayerMotor = null


func before_each() -> void:
	var entity: Node2D = ComponentFixture.entity()
	_meter = MeterComponent.new()
	entity.add_child(_meter)
	add_child_autofree(entity)
	_modifiers = PlayerModifiers.new()
	_stamina = PlayerStamina.new(_meter, _modifiers)
	_motor = PlayerMotor.new(_stamina, _modifiers)


func after_each() -> void:
	_tuning.clear_overrides()


## Speed in metres per second after holding the same input for a second.
func _settled(tilt: float, sprint: bool = false, careful: bool = false) -> float:
	var velocity: Vector2 = Vector2.ZERO
	for _frame: int in 60:
		velocity = _motor.step(velocity, Vector2.RIGHT * tilt, sprint, careful, DELTA)
	return Units.to_metres(velocity.length())


func test_gaits_reach_the_speeds_in_the_data_file() -> void:
	assert_almost_eq(_settled(1.0), _tuning.number("jog.speed_mps"), 0.001)
	assert_eq(_motor.gait, PlayerMotor.Gait.JOG)
	assert_almost_eq(_settled(1.0, true), _tuning.number("sprint.speed_mps"), 0.001)
	assert_eq(_motor.gait, PlayerMotor.Gait.SPRINT)
	assert_almost_eq(_settled(1.0, true, true), _tuning.number("walk.speed_mps"), 0.001)
	assert_eq(_motor.gait, PlayerMotor.Gait.WALK)
	assert_eq(_settled(0.0), 0.0)
	assert_eq(_motor.gait, PlayerMotor.Gait.IDLE)


func test_the_data_file_holds_the_planned_values() -> void:
	assert_eq(_tuning.number("walk.speed_mps"), 2.5)
	assert_eq(_tuning.number("jog.speed_mps"), 4.5)
	assert_eq(_tuning.number("sprint.speed_mps"), 6.5)
	assert_eq(_tuning.number("sprint.stamina_per_second"), 8.0)
	assert_eq(_tuning.number("stamina.maximum"), 100.0)


func test_the_stick_sets_the_pace_without_jumps() -> void:
	var walk_tilt: float = _tuning.number("walk.stick_tilt")
	assert_almost_eq(_settled(walk_tilt / 2.0), _tuning.number("walk.speed_mps") / 2.0, 0.001)
	assert_almost_eq(_settled(walk_tilt), _tuning.number("walk.speed_mps"), 0.001)
	assert_almost_eq(_settled(walk_tilt + 0.001), _tuning.number("walk.speed_mps"), 0.02)
	assert_lt(_settled(walk_tilt / 2.0, true), _tuning.number("walk.speed_mps"), "too slow to run")


func test_values_are_read_when_used() -> void:
	_tuning.override("jog.speed_mps", 3.0)
	assert_almost_eq(_settled(1.0), 3.0, 0.001)


func test_speed_factors_multiply() -> void:
	_modifiers.speed.append(func() -> float: return 0.5)
	_modifiers.speed.append(func() -> float: return 0.8)
	assert_almost_eq(_settled(1.0), _tuning.number("jog.speed_mps") * 0.4, 0.001)


func test_a_factor_of_zero_stops_and_prevents_dodging() -> void:
	_modifiers.speed.append(func() -> float: return 0.0)
	assert_eq(_settled(1.0), 0.0)
	assert_eq(_motor.gait, PlayerMotor.Gait.IDLE)
	assert_false(_motor.try_dodge(Vector2.RIGHT))
	assert_eq(_meter.value, 100.0, "a refused dodge is free")


func test_an_empty_meter_ends_the_sprint_until_it_has_recovered() -> void:
	_stamina.drain(200.0)
	assert_true(_stamina.exhausted)
	assert_almost_eq(_settled(1.0, true), _tuning.number("jog.speed_mps"), 0.001)
	_meter.value = _tuning.number("stamina.recover_at") - 1.0
	assert_true(_stamina.exhausted)
	_meter.value = _tuning.number("stamina.recover_at")
	assert_false(_stamina.exhausted)


func test_stamina_waits_then_returns_at_the_set_rate() -> void:
	# Spent by another feature, straight from the meter.
	assert_true(_meter.try_spend(50.0))
	var delay: int = roundi(_tuning.number("stamina.regen_delay_seconds") * 60.0)
	for _frame: int in delay - 1:
		_stamina.step(DELTA)
	assert_eq(_meter.value, 50.0)
	for _frame: int in 60:
		_stamina.step(DELTA)
	assert_almost_eq(_meter.value, 50.0 + _tuning.number("stamina.regen_per_second"), 0.5)


func test_stamina_factors() -> void:
	_modifiers.stamina_cost.append(func() -> float: return 0.5)
	_modifiers.stamina_regen.append(func() -> float: return 2.0)
	_stamina.drain(20.0)
	assert_almost_eq(_meter.value, 90.0, 0.001)
	assert_true(_stamina.try_spend(180.0))
	assert_almost_eq(_meter.value, 0.0, 0.011)
	for _frame: int in 121:
		_stamina.step(DELTA)
	assert_almost_eq(_meter.value, _tuning.number("stamina.regen_per_second") * 2.0, 1.0)


func test_a_dodge_covers_its_distance_and_costs_stamina() -> void:
	assert_true(_motor.try_dodge(Vector2(0, -3)))
	assert_almost_eq(_meter.value, 100.0 - _tuning.number("dodge.stamina"), 0.001)
	assert_true(_motor.is_invulnerable())
	var travelled: Vector2 = Vector2.ZERO
	for _frame: int in roundi(_tuning.number("dodge.seconds") * 60.0):
		travelled += _motor.step(Vector2.ZERO, Vector2.ZERO, false, false, DELTA) * DELTA
		assert_eq(_motor.gait, PlayerMotor.Gait.DODGE)
	assert_almost_eq(Units.to_metres(-travelled.y), _tuning.number("dodge.distance_m"), 0.01)
	assert_false(_motor.is_invulnerable(), "the end of a dodge can be hit")
	var after: Vector2 = _motor.step(Vector2(0, -400), Vector2.ZERO, false, false, DELTA)
	assert_ne(_motor.gait, PlayerMotor.Gait.DODGE)
	assert_lt(Units.to_metres(after.length()), _tuning.number("jog.speed_mps"))


func test_dodges_need_a_pause_and_stamina() -> void:
	assert_true(_motor.try_dodge(Vector2.RIGHT))
	assert_false(_motor.try_dodge(Vector2.RIGHT), "already dodging")
	for _frame: int in roundi(_tuning.number("dodge.seconds") * 60.0) + 1:
		_motor.step(Vector2.ZERO, Vector2.ZERO, false, false, DELTA)
	assert_false(_motor.try_dodge(Vector2.RIGHT), "cooling down")
	_settled(0.0)
	assert_true(_motor.try_dodge(Vector2.RIGHT))
	_settled(0.0)
	_settled(0.0)
	_meter.value = 1.0
	assert_false(_motor.try_dodge(Vector2.RIGHT), "too tired")
