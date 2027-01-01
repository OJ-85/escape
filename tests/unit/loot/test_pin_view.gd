extends GutTest


func test_lift_does_not_set_a_pin_or_change_the_zone() -> void:
	Rng.seed_run(3)
	var lock := LockAttempt.new(&"test.door")
	var zone := lock.zone()
	lock._phase = (zone.x + zone.y) * .5
	assert_gt(LockpickView.pin_lift(lock, 0, true), .5)
	assert_eq(LockpickView.pin_lift(lock, 1, true), 0.)
	assert_eq(LockpickView.pin_lift(lock, 0, false), 0.)
	assert_eq(lock.pins_set, 0)
	assert_eq(lock.zone(), zone)
	lock.set_pin()
	assert_eq(LockpickView.pin_lift(lock, 0, false), 1.)
