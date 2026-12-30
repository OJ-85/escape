extends GutTest
## Two runs through Coldwater Valley are not the same run, and the way between its places
## is worth a look.

const REGION: StringName = &"region.coldwater"
const SEEDS: int = 30
const MOST_SHARED: float = 0.65

var _plans: Array[RegionPlan] = []


func before_all() -> void:
	for run_seed: int in SEEDS:
		_plans.append(RegionGenerator.generate(RegionDef.find(REGION), run_seed))


func after_all() -> void:
	_plans.clear()


func _ids(plan: RegionPlan) -> Array:
	return plan.places.map(func(place: RegionPlace) -> StringName: return place.location_id)


func test_a_new_run_shows_other_places() -> void:
	var shares: Array[float] = []
	for index: int in range(1, SEEDS):
		var last: Array = _ids(_plans[index - 1])
		var now: Array = _ids(_plans[index])
		var both: int = now.filter(func(id: StringName) -> bool: return last.has(id)).size()
		shares.append(float(both) / now.size())
	shares.sort()
	assert_lte(shares[shares.size() >> 1], MOST_SHARED)


func test_runs_start_in_different_parts_and_on_every_ground_plan() -> void:
	var corners: Dictionary[Vector2i, bool] = {}
	var drawings: Dictionary[String, bool] = {}
	for plan: RegionPlan in _plans:
		corners[Vector2i(plan.start_cell() / 100.0)] = true
		drawings[plan.drawing.key.get_slice("/", 0)] = true
	assert_gte(corners.size(), 4)
	assert_eq(drawings.size(), 3)


func test_every_condition_comes_up() -> void:
	var seen: Dictionary[String, bool] = {}
	for plan: RegionPlan in _plans:
		seen[plan.condition["id"] as String] = true
	assert_eq(seen.size(), 3)


func test_one_scene_in_three_has_a_find_that_exists_nowhere_else() -> void:
	var path: String = "res://content/items/coldwater_finds.json"
	var finds: Array[String] = []
	for item: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
		finds.append(item["id"] as String)
	var tables: Array[String] = _tables_with(finds)
	var pool: Array = RegionDef.find(REGION).drawn["scenes"]["pool"]
	var special: int = 0
	for id: String in pool:
		var info: RegionPlaceInfo = RegionPlaceInfo.of(StringName(id))
		var has_find: bool = info.markers(&"container").any(
			func(marker: Dictionary) -> bool:
				return tables.has((marker["props"] as Dictionary).get("loot", ""))
		)
		special += 1 if has_find else 0
	assert_gte(special * 3, pool.size())
	for plan: RegionPlan in _plans:
		assert_gte(_scenes(plan, pool), 12, "enough of them in every run")


func _tables_with(finds: Array) -> Array[String]:
	var path: String = "res://content/loot/coldwater/scenes.json"
	var result: Array[String] = []
	for table: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
		for roll: Dictionary in table["rolls"]:
			if finds.has(roll.get("item", "")) and not result.has(table["id"]):
				result.append(table["id"] as String)
	return result


func _scenes(plan: RegionPlan, pool: Array) -> int:
	return _ids(plan).filter(func(id: StringName) -> bool: return pool.has(String(id))).size()
