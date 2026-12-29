extends GutTest
## How the boat answers the helm.

const STEP: float = 1.0 / 60.0

var motor: BoatMotor = null


func before_each() -> void:
	motor = BoatMotor.new(Content.tuning(&"boat").table("handling"))


func _run(wish: Vector2, gear: BoatMotor.Gear, seconds: float) -> Vector2:
	var velocity: Vector2 = Vector2.ZERO
	for _frame: int in roundi(seconds / STEP):
		velocity = motor.step(wish, gear, Vector2.ZERO, STEP)
	return velocity


func test_each_gear_has_its_speed() -> void:
	var slow: Vector2 = _run(Vector2.RIGHT, BoatMotor.Gear.SLOW, 5.0)
	assert_almost_eq(slow.length(), motor.top_speed(BoatMotor.Gear.SLOW), 1.0)
	var full: Vector2 = _run(Vector2.RIGHT, BoatMotor.Gear.FULL, 5.0)
	assert_almost_eq(full.length(), motor.top_speed(BoatMotor.Gear.FULL), 1.0)


func test_without_a_wish_it_drifts_on_for_a_while() -> void:
	var full: Vector2 = _run(Vector2.RIGHT, BoatMotor.Gear.FULL, 5.0)
	var after: Vector2 = _run(Vector2.ZERO, BoatMotor.Gear.FULL, 1.0)
	assert_eq(motor.gear, BoatMotor.Gear.DRIFT)
	assert_between(after.length(), full.length() * 0.4, full.length() * 0.9)
	assert_lt(_run(Vector2.ZERO, BoatMotor.Gear.SLOW, 15.0).length(), 2.0)


func test_it_turns_better_with_way_on() -> void:
	motor.step(Vector2.DOWN, BoatMotor.Gear.SLOW, Vector2.ZERO, STEP)
	var at_rest: float = motor.heading
	motor.heading = 0.0
	_run(Vector2.RIGHT, BoatMotor.Gear.SLOW, 5.0)
	motor.step(Vector2.DOWN, BoatMotor.Gear.SLOW, Vector2.ZERO, STEP)
	assert_gt(motor.heading, at_rest * 1.5)


func test_it_turns_the_short_way_and_arrives() -> void:
	motor.heading = deg_to_rad(170.0)
	_run(Vector2.from_angle(deg_to_rad(-170.0)), BoatMotor.Gear.SLOW, 3.0)
	assert_almost_eq(angle_difference(motor.heading, deg_to_rad(-170.0)), 0.0, 0.01)


func test_the_current_carries_a_boat_that_lies_still() -> void:
	var over_ground: Vector2 = motor.step(
		Vector2.ZERO, BoatMotor.Gear.DRIFT, Vector2(14.0, 3.0), STEP
	)
	assert_eq(over_ground, Vector2(14.0, 3.0))


func test_running_into_a_wall_takes_the_way_off() -> void:
	_run(Vector2.RIGHT, BoatMotor.Gear.FULL, 5.0)
	motor.stop_against(Vector2.LEFT)
	assert_almost_eq(motor.way.length(), 0.0, 0.1)
