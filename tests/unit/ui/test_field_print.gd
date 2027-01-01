extends GutTest


func test_only_unused_plates_recede_and_high_contrast_keeps_every_plate() -> void:
	assert_lt(UiFieldPrint.plate_opacity(false, false), 1.)
	assert_eq(UiFieldPrint.plate_opacity(false, true), 1.)
	assert_eq(UiFieldPrint.plate_opacity(true, false), 1.)


func test_the_last_round_and_an_empty_gun_never_look_the_same() -> void:
	for capacity: int in [1, 4, 8, 15, 30]:
		var cuts := mini(10, capacity)
		assert_eq(WeaponHud.lit_cuts(0, capacity, cuts), 0)
		assert_eq(WeaponHud.lit_cuts(1, capacity, cuts), 1)
		assert_eq(WeaponHud.lit_cuts(capacity, capacity, cuts), cuts)
		assert_eq(WeaponHud.lit_cuts(capacity + 1, capacity, cuts), cuts)
