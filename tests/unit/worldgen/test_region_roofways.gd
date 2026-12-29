extends GutTest
## The ways from roof to roof: they join every place, and nobody can walk off them.

const SEEDS: int = 200

var _plan: RegionPlan = null
var _ways: RegionRoofways = null


func _make(run_seed: int) -> void:
	_plan = RegionGenerator.generate(RegionDef.find(&"region.sandbox.roofs"), run_seed)
	_ways = RegionRoofways.new(_plan, run_seed)


func test_every_roof_is_joined_whatever_the_seed() -> void:
	var kinds: Dictionary[int, bool] = {}
	for run_seed: int in SEEDS:
		_make(run_seed)
		assert_eq(RegionRoofways.cut_off(_plan), [] as Array[StringName])
		var seen: Array[int] = [0]
		for _round: int in _plan.places.size():
			for link: Dictionary in _ways.links:
				kinds[link["kind"] as int] = true
				for way: Array in [[link["a"], link["b"]], [link["b"], link["a"]]]:
					if way[0] in seen and way[1] not in seen:
						seen.append(way[1])
		assert_eq(seen.size(), _plan.places.size(), "seed %d" % run_seed)
	assert_eq(kinds.size(), 3, "catwalks, broken ones and cables all turn up")


func test_the_same_seed_gives_the_same_ways() -> void:
	_make(12)
	var again: RegionRoofways = RegionRoofways.new(_plan, 12)
	assert_eq_deep(again.walk, _ways.walk)
	assert_eq_deep(again.cables, _ways.cables)


func test_nobody_can_walk_off() -> void:
	for run_seed: int in 40:
		_make(run_seed)
		for cell: Vector2i in _ways.walk:
			for side: Vector2i in RegionRoofways.SIDES:
				var beside: Vector2i = cell + side
				var is_safe: bool = (
					_ways.walk.has(beside)
					or _ways.gaps.has(beside)
					or _plan.places.any(
						func(place: RegionPlace) -> bool: return place.area().has_point(beside)
					)
				)
				if not is_safe or _ways.gaps.has(cell):
					fail_test("%s is open with seed %d" % [beside, run_seed])
					return
	pass_test("checked")


func test_a_place_that_no_way_can_reach_is_reported() -> void:
	_make(3)
	var lonely: RegionPlace = _plan.places[0]
	lonely.blocks.position += Vector2i(8, 8)
	assert_eq(RegionRoofways.cut_off(_plan).size(), 3, "the other three are not with the first")


func test_a_region_without_the_rule_has_none() -> void:
	var plan: RegionPlan = RegionGenerator.generate(RegionDef.find(&"region.sandbox.town"), 1)
	assert_true(RegionRoofways.new(plan, 1).links.is_empty())
