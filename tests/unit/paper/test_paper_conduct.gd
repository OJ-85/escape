extends GutTest
## What gives a false contractor away, and how the faults weigh against each other.


func _conduct(field: String) -> PaperConduct:
	var conduct: PaperConduct = PaperConduct.new()
	conduct.set(field, true)
	return conduct


func test_somebody_who_behaves_is_no_news() -> void:
	var conduct: PaperConduct = PaperConduct.new()
	assert_eq(conduct.rate(), 0.0)
	assert_eq(conduct.worst(), PaperConduct.NOTHING)


func test_each_fault_is_found_and_costs_something() -> void:
	var table: Dictionary[String, StringName] = {
		"is_armed": PaperConduct.WEAPON,
		"is_sprinting": PaperConduct.SPRINT,
		"is_sneaking": PaperConduct.SNEAK,
		"shows_face": PaperConduct.FACE,
		"is_out_of_line": PaperConduct.LINE,
		"is_trespassing": PaperConduct.TRESPASS,
	}
	for field: String in table:
		var conduct: PaperConduct = _conduct(field)
		assert_eq(conduct.faults(), [table[field]] as Array[StringName], field)
		assert_gt(conduct.rate(), 0.0, field)


func test_faults_add_up_and_the_worst_is_named() -> void:
	var conduct: PaperConduct = _conduct("is_trespassing")
	conduct.is_armed = true
	assert_eq(conduct.worst(), PaperConduct.WEAPON)
	assert_almost_eq(
		conduct.rate(),
		PaperConduct.rate_of(PaperConduct.WEAPON) + PaperConduct.rate_of(PaperConduct.TRESPASS),
		0.001
	)


func test_veins_show_only_near_by_and_only_with_enough_pallor() -> void:
	for row: Array in [[60.0, 3.0, true], [60.0, 9.0, false], [49.0, 3.0, false]]:
		var conduct: PaperConduct = PaperConduct.new()
		conduct.viral_load = row[0] as float
		conduct.nearest_m = row[1] as float
		assert_eq(PaperConduct.VEINS in conduct.faults(), row[2] as bool, str(row))


func test_every_fault_leaves_time_to_react() -> void:
	for fault: StringName in [
		PaperConduct.WEAPON, PaperConduct.SPRINT, PaperConduct.SNEAK, PaperConduct.FACE
	]:
		assert_gt(1.0 / PaperConduct.rate_of(fault), 2.0, "%s, in seconds" % fault)


func test_the_panel_has_words_for_every_fault() -> void:
	for fault: StringName in [
		PaperConduct.WEAPON,
		PaperConduct.SPRINT,
		PaperConduct.SNEAK,
		PaperConduct.FACE,
		PaperConduct.LINE,
		PaperConduct.TRESPASS,
		PaperConduct.VEINS,
		PaperConduct.CLOSE,
	]:
		var key: StringName = StringName("paper.panel.%s" % fault)
		assert_ne(Localization.text(key), String(key))
