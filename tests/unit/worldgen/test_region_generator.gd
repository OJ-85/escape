extends GutTest
## Laying out a region: every seed gives a region that can be played, and always the same one.

const SEEDS: int = 200
const TOWN: StringName = &"region.sandbox.town"
const FIELD: StringName = &"region.sandbox.field"


func _town() -> RegionDef:
	return RegionDef.find(TOWN)


## A copy of the test town that a test may change.
func _changed(change: Callable) -> RegionDef:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_town().origin))
	change.call(data)
	var def: RegionDef = RegionDef.new()
	def.populate(data)
	return def


func test_every_seed_gives_a_region_that_can_be_played() -> void:
	var layouts: Dictionary[String, bool] = {}
	for run_seed: int in SEEDS:
		var plan: RegionPlan = RegionGenerator.generate(_town(), run_seed)
		assert_eq(RegionCheck.layout_problems(plan), PackedStringArray(), "seed %d" % run_seed)
		var fill: RegionFill = RegionFill.new(plan, run_seed)
		assert_eq(RegionCheck.reach_problems(fill), PackedStringArray(), "seed %d" % run_seed)
		layouts[JSON.stringify(plan.to_dict())] = true
	assert_gt(layouts.size(), SEEDS * 0.95, "layouts differ from run to run")


func test_the_same_seed_gives_the_same_region() -> void:
	for region: StringName in [TOWN, FIELD]:
		var def: RegionDef = RegionDef.find(region)
		var plan: RegionPlan = RegionGenerator.generate(def, 77)
		var again: RegionPlan = RegionGenerator.generate(def, 77)
		assert_eq_deep(again.to_dict(), plan.to_dict())
		var fill: RegionFill = RegionFill.new(plan, 77)
		var fill_again: RegionFill = RegionFill.new(again, 77)
		assert_eq(fill_again.tiles, fill.tiles)
		assert_eq(fill_again.cells, fill.cells)
		assert_eq(str(fill_again.props), str(fill.props))


## Fixed values, so that a change of the engine or of the code that would move the houses of
## players who start again with an old seed does not go unnoticed.
func test_the_layout_of_a_seed_never_changes() -> void:
	var plan: RegionPlan = RegionGenerator.generate(_town(), 1)
	var text: String = JSON.stringify(plan.to_dict())
	assert_eq(text.sha256_text().left(12), "d7a779becd52")


func test_the_rules_of_landmarks_hold() -> void:
	for run_seed: int in 50:
		var plan: RegionPlan = RegionGenerator.generate(_town(), run_seed)
		var cabin: RegionPlace = plan.place(&"location.worldgen.cabin")
		var clinic: RegionPlace = plan.place(&"location.worldgen.clinic")
		var bridge: RegionPlace = plan.place(&"location.worldgen.bridge")
		var depot: RegionPlace = plan.place(&"location.worldgen.depot")
		assert_gte(RegionGenerator.blocks_between(cabin.blocks, clinic.blocks), 2)
		assert_gte(RegionGenerator.blocks_between(cabin.blocks, bridge.blocks), 2)
		assert_eq(depot.blocks.size, Vector2i(2, 1), "a large place takes two blocks")
		assert_eq(bridge.area().end.x, plan.def.inner().end.x, "a crossing stands at the edge")
		assert_between(plan.places.size(), 5 + 3, 5 + 5)


func test_distance_between_blocks() -> void:
	var one: Rect2i = Rect2i(1, 1, 1, 1)
	assert_eq(RegionGenerator.blocks_between(one, Rect2i(2, 2, 1, 1)), 1)
	assert_eq(RegionGenerator.blocks_between(one, Rect2i(4, 1, 2, 1)), 3)
	assert_eq(RegionGenerator.blocks_between(Rect2i(4, 1, 2, 1), one), 3)
	assert_eq(RegionGenerator.blocks_between(one, one), 0)


func test_a_near_rule_keeps_places_together() -> void:
	var def: RegionDef = _changed(
		func(data: Dictionary) -> void:
			var rule: Dictionary = {"from": "location.worldgen.cabin", "blocks": 1.0}
			data["landmarks"][3] = {"location": "location.worldgen.water_tower", "near": [rule]}
	)
	for run_seed: int in 30:
		var plan: RegionPlan = RegionGenerator.generate(def, run_seed)
		var tower: RegionPlace = plan.place(&"location.worldgen.water_tower")
		var cabin: RegionPlace = plan.place(&"location.worldgen.cabin")
		assert_eq(RegionGenerator.blocks_between(tower.blocks, cabin.blocks), 1)


func test_rules_without_a_solution_are_reported() -> void:
	var def: RegionDef = _changed(func(data: Dictionary) -> void: data["blocks"] = [2.0, 2.0])
	assert_null(RegionGenerator.generate(def, 1))
	assert_push_error("no layout found")


func test_a_plan_survives_saving() -> void:
	var plan: RegionPlan = RegionGenerator.generate(_town(), 9)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(plan.to_dict()))
	var loaded: RegionPlan = RegionPlan.from_dict(_town(), saved)
	assert_eq_deep(loaded.to_dict(), plan.to_dict())
	saved["places"].pop_back()
	saved["places"].pop_front()
	assert_null(RegionPlan.from_dict(_town(), saved), "a landmark is missing")


func test_the_check_finds_a_place_that_is_walled_in() -> void:
	var plan: RegionPlan = RegionGenerator.generate(_town(), 3)
	var fill: RegionFill = RegionFill.new(plan, 3)
	var shut: Rect2i = plan.place(&"location.worldgen.clinic").area().grow(1)
	for y: int in range(shut.position.y, shut.end.y):
		for x: int in range(shut.position.x, shut.end.x):
			if fill.cell_kind(Vector2i(x, y)) != RegionFill.Cell.PLACE_OPEN:
				fill.cells[y * fill.size.x + x] = RegionFill.Cell.SOLID
	var problems: PackedStringArray = RegionCheck.reach_problems(fill)
	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "exit of location.worldgen.clinic")


func test_every_shipped_region_can_be_played() -> void:
	for def: ContentDef in Content.registry(&"regions").all():
		for run_seed: int in 20:
			var plan: RegionPlan = RegionGenerator.generate(def as RegionDef, run_seed)
			assert_eq(RegionCheck.layout_problems(plan), PackedStringArray(), def.id)
			var fill: RegionFill = RegionFill.new(plan, run_seed)
			assert_eq(RegionCheck.reach_problems(fill), PackedStringArray(), def.id)
	pass_test("checked")
