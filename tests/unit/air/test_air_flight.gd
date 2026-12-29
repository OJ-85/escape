extends GutTest
## The flight over the Line: what sees the helicopter, what hurts it, and whether the course is
## fair on every seed and difficulty.

const Autopilot: GDScript = preload("res://tests/unit/air/air_autopilot.gd")
const STEP: float = 1.0 / 30.0
const LIMIT: float = 200.0


func after_each() -> void:
	Content.tuning(&"air").clear_overrides()


func _random(number: int) -> RandomNumberGenerator:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = number
	return random


## A flight over ground with nothing on it.
func _empty() -> AirFlight:
	var course: AirFlightCourse = AirFlightCourse.make(_random(1))
	course.masts.clear()
	course.smokes.clear()
	course.smoke_radii.clear()
	course.beams.clear()
	course.drone_waves.clear()
	return AirFlight.new(course, _random(2))


func _fly(number: int, harm: float, is_bot: bool) -> AirFlight:
	var course: AirFlightCourse = AirFlightCourse.make(_random(number))
	var flight: AirFlight = AirFlight.new(course, _random(number + 1000), harm)
	var pilot: Autopilot = Autopilot.new() as Autopilot
	while not flight.is_over and flight.seconds < LIMIT:
		flight.advance(STEP, pilot.steer(flight) if is_bot else Vector2.ZERO)
	return flight


func _advance(flight: AirFlight, seconds: float, steer: Vector2 = Vector2.ZERO) -> void:
	for _step: int in roundi(seconds / STEP):
		flight.advance(STEP, steer)


func _drone_at(flight: AirFlight, at: Vector2) -> AirFlight.Drone:
	var drone: AirFlight.Drone = AirFlight.Drone.new()
	drone.at = at
	drone.battery = 100.0
	drone.last_seen = flight.at
	flight.drones.append(drone)
	return drone


func test_the_same_seed_gives_the_same_course() -> void:
	var first: AirFlightCourse = AirFlightCourse.make(_random(7))
	var second: AirFlightCourse = AirFlightCourse.make(_random(7))
	assert_eq(first.masts, second.masts)
	assert_eq(first.smokes, second.smokes)
	assert_ne(first.masts, AirFlightCourse.make(_random(8)).masts)


func test_there_is_always_a_way_between_two_masts() -> void:
	for number: int in 30:
		var masts: PackedVector2Array = AirFlightCourse.make(_random(number)).masts
		assert_gt(masts.size(), 15)
		for index: int in masts.size():
			for other: int in index:
				assert_gt(masts[index].distance_to(masts[other]), 40.0)


func test_steering_changes_speed_and_stays_inside() -> void:
	var flight: AirFlight = _empty()
	_advance(flight, 2.0, Vector2(1, 0))
	assert_almost_eq(flight.velocity.x, 42.0, 0.1)
	_advance(flight, 2.0, Vector2(-1, 0))
	assert_almost_eq(flight.velocity.x, 20.0, 0.1)
	_advance(flight, 10.0, Vector2(0, 1))
	assert_eq(flight.at.y, flight.course.half_width)


func test_light_gives_it_away_and_smoke_hides_it() -> void:
	var flight: AirFlight = _empty()
	watch_signals(flight)
	var beam: AirFlightCourse.Beam = AirFlightCourse.Beam.new()
	beam.site = Vector2(40, 0)
	beam.reach = 80.0
	flight.course.beams.append(beam)
	beam.spot = Vector2(6, 0)
	_advance(flight, 1.4)
	assert_true(flight.is_certain())
	assert_signal_emitted(flight, "seen")
	flight.course.smokes.append(flight.at)
	flight.course.smoke_radii.append(100.0)
	_advance(flight, 1.0)
	assert_true(flight.is_hidden)
	assert_false(flight.is_lit)
	assert_signal_emitted(flight, "lost_sight")


func test_drones_shoot_only_at_what_they_know() -> void:
	var flight: AirFlight = _empty()
	watch_signals(flight)
	_drone_at(flight, Vector2(120, 60))
	_advance(flight, 0.5)
	assert_signal_not_emitted(flight, "shot_fired")
	flight.exposure = 1.0
	_advance(flight, 1.5)
	assert_signal_emitted(flight, "shot_fired")


func test_a_flare_draws_the_drones() -> void:
	var flight: AirFlight = _empty()
	var drone: AirFlight.Drone = _drone_at(flight, Vector2(40, 40))
	flight.exposure = 1.0
	_advance(flight, 0.1)
	assert_true(flight.burn_flare())
	var flare: Vector2 = flight.flares[0].at
	assert_false(flight.is_certain())
	_advance(flight, 2.0)
	assert_eq(drone.last_seen, flare)
	for _count: int in 3:
		flight.burn_flare()
	assert_false(flight.burn_flare(), "there are only four")


func test_masts_hurt_once_and_bring_drones_down() -> void:
	var flight: AirFlight = _empty()
	watch_signals(flight)
	flight.course.masts.append(Vector2(30, 0))
	_advance(flight, 2.0)
	assert_almost_eq(flight.hull, 74.0, 0.01)
	flight.course.masts.append(Vector2(200, 80))
	_drone_at(flight, Vector2(200, 80))
	_advance(flight, STEP)
	assert_eq(flight.drones.size(), 0)
	assert_signal_emitted(flight, "drone_down")


func test_the_line_shoots_where_it_will_be() -> void:
	Content.tuning(&"air").override("flight.guns.error_m", 0.0)
	var flight: AirFlight = _empty()
	watch_signals(flight)
	flight.at.x = flight.course.line - 400.0
	_advance(flight, 1.4)
	assert_signal_emitted(flight, "line_ahead")
	assert_signal_emitted(flight, "shell_burst")
	assert_almost_eq(flight.hull, 86.0, 0.01, "straight on is hit")
	var dodging: AirFlight = _empty()
	dodging.at.x = flight.course.line - 400.0
	_advance(dodging, 0.1)
	_advance(dodging, 1.3, Vector2(0, 1))
	assert_eq(dodging.hull, dodging.hull_max, "turning away is not")


func test_help_aboard_makes_it_hold_longer() -> void:
	var course: AirFlightCourse = AirFlightCourse.make(_random(1))
	assert_eq(AirFlight.new(course, _random(1), 1.0, true).hull_max, 125.0)


func test_somebody_careful_gets_through_on_almost_every_seed() -> void:
	# Story, Standard and Harsh, as in content/tuning/progression.json.
	var least: Dictionary[float, int] = {0.6: 19, 1.0: 18, 1.35: 13}
	for harm: float in least:
		var won: int = 0
		var hull: float = 0.0
		var time: float = 0.0
		for number: int in 20:
			var flight: AirFlight = _fly(number, harm, true)
			won += int(flight.hull > 0.0 and flight.is_over)
			hull += flight.hull / 20.0
			time += flight.seconds / 20.0
		gut.p("harm %.2f: %d of 20 through, hull %.0f, %.0f s" % [harm, won, hull, time])
		assert_gte(won, least[harm])


func test_flying_straight_on_is_not_enough() -> void:
	var won: int = 0
	for number: int in 20:
		won += int(_fly(number, 1.0, false).hull > 0.0)
	gut.p("straight on: %d of 20 through" % won)
	assert_lt(won, 6)


func test_a_transponder_fools_drones_and_helps_the_guns() -> void:
	var plain: AirFlight = _empty()
	var marked: AirFlight = _empty()
	marked.has_transponder = true
	for flight: AirFlight in [plain, marked]:
		_drone_at(flight, flight.at + Vector2(10.0, 5.0))
		_advance(flight, 0.5)
	assert_gt(plain.exposure, 0.0)
	assert_eq(marked.exposure, 0.0, "one of the family")
	var shells: Array[int] = [0, 0]
	for index: int in 2:
		var flight: AirFlight = [plain, marked][index]
		flight.drones.clear()
		flight.at.x = flight.course.line - 300.0
		flight.shell_burst.connect(func(_at: Vector2) -> void: shells[index] += 1)
		_advance(flight, 6.0)
	assert_gt(shells[1], shells[0], "the guns know the box")
