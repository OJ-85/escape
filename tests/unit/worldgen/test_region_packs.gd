extends GutTest
## The packs on the roads of a region, tested with Millrace.

const RUN: int = 4

var _fill: RegionFill = null


func before_all() -> void:
	var plan: RegionPlan = RegionGenerator.generate(RegionDef.find(&"region.millrace"), RUN)
	_fill = RegionFill.new(plan, RUN)


func after_all() -> void:
	_fill = null


func _dealt(day: int) -> RegionPacks:
	var packs: RegionPacks = RegionPacks.new(_fill)
	packs.deal(RUN, day)
	return packs


func _rule(key: String) -> int:
	return int(_fill.plan.def.population["packs"][key] as float)


func test_they_stand_elsewhere_every_day() -> void:
	assert_eq(_dealt(2).packs, _dealt(2).packs)
	assert_ne(_dealt(2).packs, _dealt(3).packs)


func test_the_start_is_calm_and_they_keep_apart() -> void:
	var packs: Array[Dictionary] = _dealt(1).packs
	assert_eq(packs.size(), _rule("count") + _rule("more_at_night"), "there is room for all")
	for pack: Dictionary in packs:
		var cell: Vector2 = pack["cell"] as Vector2i
		assert_gt(cell.distance_to(_fill.plan.start_cell()), RegionPacks.CALM_M)
		assert_gt((pack["members"] as Array).size(), 0)
		for other: Dictionary in packs:
			if other != pack:
				assert_gt(cell.distance_to(other["cell"] as Vector2i), 10.0)


func test_some_only_come_out_in_the_dark() -> void:
	var by_day: int = _dealt(1).take_near(Vector2.ZERO, 0.0, 9999.0, false).size()
	var at_night: int = _dealt(1).take_near(Vector2.ZERO, 0.0, 9999.0, true).size()
	assert_gt(by_day, 0)
	assert_gt(at_night, by_day)


func test_those_who_are_taken_are_gone_until_they_are_put_back() -> void:
	var packs: RegionPacks = _dealt(1)
	var before: int = packs.packs.size()
	var cell: Vector2i = packs.packs[0]["cell"]
	assert_eq(packs.take_near(Vector2(cell), 0.0, 1.0, true).size(), 1)
	assert_eq(packs.packs.size(), before - 1)
	packs.put_back(cell, packs.types[0])
	packs.put_back(cell, packs.types[0])
	assert_eq(packs.packs[-1]["members"], [0, 0])


func test_a_save_keeps_them_and_an_old_save_has_none() -> void:
	var packs: RegionPacks = _dealt(1)
	packs.packs.pop_back()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(packs.save_state()))
	var loaded: RegionPacks = RegionPacks.new(_fill)
	assert_true(loaded.load_state(saved))
	assert_eq(JSON.stringify(loaded.packs), JSON.stringify(packs.packs))
	assert_false(RegionPacks.new(_fill).load_state({}))


func test_the_night_makes_them_worse() -> void:
	var packs: RegionPacks = _dealt(1)
	assert_gt(packs.hearing_m(0.0), packs.hearing_m(1.0))
	assert_gt(packs.speed_scale(0.0), 1.0)
	assert_eq(packs.speed_scale(1.0), 1.0)
	assert_gt(packs.night_members().size(), 0)
