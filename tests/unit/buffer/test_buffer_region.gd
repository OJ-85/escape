extends GutTest
## The rules of The Buffer: every run can be played, and has what the story counts on.

const SEEDS: int = 200
const REGION: StringName = &"region.buffer"
const PLACE: String = "location.buffer.%s"
const ALWAYS: Array[String] = [
	"treeline",
	"checkpoint_9",
	"gavel_field",
	"relay_station",
	"pump_station",
	"last_house",
	"post_kestrel",
	"field_hospital",
	"river_boom",
	"culvert_camp",
	"burnt_post",
	"trench_line",
	"quarantine_pens",
	"motor_pool",
	"drone_shed",
]
## Marks that other parts of the game look for.
const STORY_MARKS: Dictionary[String, Array] = {
	"checkpoint_9":
	["buffer.checkpoint.gate", "buffer.checkpoint.blood_test", "buffer.checkpoint.office"],
	"relay_station": ["buffer.relay.radio", "buffer.relay.beacon", "buffer.relay.wren"],
	"burnt_post": ["buffer.parley"],
	"motor_pool": ["buffer.motor_pool.uniform"],
	"gavel_field": ["buffer.gavel.nest", "buffer.gavel.centre"],
}


func _def() -> RegionDef:
	return RegionDef.find(REGION)


func _info(place: String) -> RegionPlaceInfo:
	return RegionPlaceInfo.of(StringName(PLACE % place))


func _all_places() -> Array[RegionPlaceInfo]:
	var result: Array[RegionPlaceInfo] = []
	for entry: Dictionary in _def().landmarks + _def().crossings:
		result.append(RegionPlaceInfo.of(StringName(entry["location"] as String)))
	for id: String in _def().sites["pool"]:
		result.append(RegionPlaceInfo.of(StringName(id)))
	return result


func _count(info: RegionPlaceInfo, type: StringName) -> int:
	return info.markers(type).size()


func test_every_seed_can_be_played() -> void:
	var layouts: Dictionary[String, bool] = {}
	for run_seed: int in SEEDS:
		var plan: RegionPlan = RegionGenerator.generate(_def(), run_seed)
		var fill: RegionFill = RegionFill.new(plan, run_seed)
		assert_eq(RegionCheck.layout_problems(plan), PackedStringArray(), "seed %d" % run_seed)
		assert_eq(RegionCheck.reach_problems(fill), PackedStringArray(), "seed %d" % run_seed)
		layouts[JSON.stringify(plan.to_dict())] = true
	assert_eq(layouts.size(), SEEDS, "every run has its own layout")


func test_the_landmarks_are_there_in_every_run() -> void:
	for run_seed: int in 20:
		var plan: RegionPlan = RegionGenerator.generate(_def(), run_seed)
		for place: String in ALWAYS:
			assert_not_null(plan.place(StringName(PLACE % place)), place)


func test_it_has_the_content_the_plan_asks_for() -> void:
	var counts: Dictionary[StringName, int] = {}
	for info: RegionPlaceInfo in _all_places():
		for type: StringName in [&"hideout", &"start", &"crossing"]:
			counts[type] = counts.get(type, 0) + _count(info, type)
	assert_eq(_all_places().size(), 25)
	assert_eq(counts, {&"hideout": 2, &"start": 1, &"crossing": 2})


func test_the_marks_of_the_story_are_there() -> void:
	for place: String in STORY_MARKS:
		var ids: Array[String] = []
		for marker: Dictionary in _info(place).markers(&"marker"):
			ids.append((marker["props"] as Dictionary).get("id", "") as String)
		for mark: String in STORY_MARKS[place]:
			assert_has(ids, mark, place)


func test_a_hideout_has_everything_a_home_needs() -> void:
	for place: String in ["pump_station", "last_house"]:
		for type: String in ["rest", "generator", "stash", "workbench", "stove", "escape_board"]:
			assert_eq(_count(_info(place), StringName(type)), 1, "%s in %s" % [type, place])


func test_a_place_with_machines_has_a_fuse_box() -> void:
	for info: RegionPlaceInfo in _all_places():
		if _count(info, &"post") > 0:
			assert_eq(_count(info, &"fuse_box"), 1, String(info.id))


func test_nobody_shoots_on_sight_where_people_talk() -> void:
	for place: String in ["culvert_camp", "burnt_post", "field_hospital", "treeline"]:
		assert_eq(_count(_info(place), &"post"), 0, place)
		for marker: Dictionary in _info(place).markers(&"spawn"):
			var enemy: String = (marker["props"] as Dictionary).get("enemy", "") as String
			assert_false(enemy.contains("fca"), place)
