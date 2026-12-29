extends GutTest
## The pins of a lock, without a door.


func before_each() -> void:
	Rng.seed_run(3)


## Lets the pointer sweep until it is in the zone, or out of it.
func _wait_for(attempt: LockAttempt, inside: bool) -> void:
	for _step: int in 600:
		if attempt.is_in_zone() == inside:
			return
		attempt.advance(0.01)
	fail_test("the pointer never gets there")


func test_good_timing_opens_it() -> void:
	var attempt: LockAttempt = LockAttempt.new(&"test.door")
	for pin: int in attempt.pins:
		assert_eq(attempt.pins_set, pin)
		_wait_for(attempt, true)
		var last: bool = pin == attempt.pins - 1
		var wanted: LockAttempt.Result = LockAttempt.Result.SET
		if last:
			wanted = LockAttempt.Result.OPEN
		assert_eq(attempt.try_pin(), wanted)
	assert_true(attempt.is_open())


func test_slips_break_the_lockpick_but_keep_the_pins() -> void:
	var attempt: LockAttempt = LockAttempt.new(&"test.door")
	_wait_for(attempt, true)
	attempt.try_pin()
	_wait_for(attempt, false)
	for _slip: int in Content.tuning(&"loot").integer("lock.slips_per_pick") - 1:
		assert_eq(attempt.try_pin(), LockAttempt.Result.SLIP)
	assert_eq(attempt.try_pin(), LockAttempt.Result.BROKE)
	assert_eq(attempt.slips, 0, "a new lockpick starts fresh")
	assert_eq(attempt.pins_set, 1)


func test_zones_lie_on_the_track_and_belong_to_the_lock() -> void:
	for index: int in 50:
		var id: StringName = StringName("door_%d" % index)
		var attempt: LockAttempt = LockAttempt.new(id)
		var again: LockAttempt = LockAttempt.new(id)
		for _pin: int in attempt.pins:
			assert_between(attempt.zone().x, 0.0, 1.0)
			assert_between(attempt.zone().y, attempt.zone().x + 0.05, 1.0)
			assert_eq(attempt.zone(), again.zone())
			attempt.set_pin()
			again.set_pin()
