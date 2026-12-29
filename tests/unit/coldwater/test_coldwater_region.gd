extends GutTest
## The rules of Coldwater Valley: every run can be crossed, and has what the story counts on.

const SEEDS: int = 200
const REGION: StringName = &"region.coldwater"
const PLACE: String = "location.coldwater.%s"
## Quests and routes count on these.
const ALWAYS: Array[String] = [
	"ranger_station",
	"orchard_farm",
	"tanner_field",
	"choir_hall",
	"mine",
	"sawmill",
	"creamery",
	"fire_tower",
	"assay_office",
	"old_chapel",
	"beekeeper",
	"company_row",
	"spillway",
	"logging_gate",
]
const MARKERS: Dictionary[String, Array] = {
	"choir_hall": ["choir.hall", "choir.aurel", "choir.solvay", "choir.yard", "choir.fire"],
	"tanner_field": ["tanner.plane", "tanner.hangar", "tanner.office"],
	"fire_tower": ["solvay.notes", "fire_tower.foot", "fire_tower.top"],
	"assay_office": ["assay.surveyor"],
	"mine": ["mine.gate"],
	"old_chapel": ["chapel.altar", "chapel.graves"],
	"beekeeper": ["beekeeper.hives"],
	"company_row": ["company_row.graves"],
	"logging_gate": ["crossing.gate"],
	"spillway": ["spillway.gate"],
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
		for type: StringName in [&"hideout", &"den", &"start", &"crossing"]:
			counts[type] = counts.get(type, 0) + info.markers(type).size()
	assert_eq(_all_places().size(), 25)
	assert_eq(counts, {&"hideout": 2, &"den": 3, &"start": 1, &"crossing": 2})


func test_a_hideout_has_everything_a_home_needs() -> void:
	for place: String in ["ranger_station", "orchard_farm"]:
		for type: String in ["rest", "generator", "stash", "workbench", "stove", "escape_board"]:
			assert_eq(_info(place).markers(StringName(type)).size(), 1, "%s in %s" % [type, place])


func test_the_story_finds_its_markers() -> void:
	for place: String in MARKERS:
		var ids: Array[String] = []
		for marker: Dictionary in _info(place).markers(&"marker"):
			ids.append((marker["props"] as Dictionary)["id"] as String)
		for id: String in MARKERS[place]:
			assert_has(ids, "coldwater.%s" % id)


func test_nothing_infected_is_placed_among_the_choir() -> void:
	var traders: int = 0
	for marker: Dictionary in _info("choir_hall").markers(&"spawn"):
		var props: Dictionary = marker["props"]
		assert_false(props.has("enemy"))
		traders += int(props["npc"] == "npc.coldwater.wick")
	assert_eq(traders, 1)
