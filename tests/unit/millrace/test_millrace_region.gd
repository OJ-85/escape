extends GutTest
## The rules of Millrace: every run can be played, and has what the story counts on.

const SEEDS: int = 200
const REGION: StringName = &"region.millrace"
const CROSSING: StringName = &"crossing.millrace_brennock"
const PLACE: String = "location.millrace.%s"
const LANDMARKS: Array[String] = [
	"line_depot",
	"firehouse",
	"school",
	"strip_mall",
	"water_tower",
	"station",
	"church",
	"river_bridge",
]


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
		for place: String in LANDMARKS + ["radio_shop", "clinic"]:
			assert_not_null(plan.place(StringName(PLACE % place)), place)
		var depot: RegionPlace = plan.place(StringName(PLACE % "line_depot"))
		var home: RegionPlace = plan.place(StringName(PLACE % "firehouse"))
		assert_lte(RegionGenerator.blocks_between(depot.blocks, home.blocks), 2)


func test_it_has_the_content_the_plan_asks_for() -> void:
	var counts: Dictionary[StringName, int] = {}
	for info: RegionPlaceInfo in _all_places():
		for type: StringName in [&"hideout", &"den", &"start", &"crossing"]:
			counts[type] = counts.get(type, 0) + info.markers(type).size()
	assert_eq(_all_places().size(), 25)
	assert_eq(counts, {&"hideout": 2, &"den": 3, &"start": 1, &"crossing": 1})


func test_a_hideout_has_everything_a_home_needs() -> void:
	for place: String in ["firehouse", "radio_shop"]:
		for type: String in ["rest", "generator", "stash", "workbench", "stove", "escape_board"]:
			assert_eq(_info(place).markers(StringName(type)).size(), 1, "%s in %s" % [type, place])


func test_the_trader_lives_away_from_the_infected() -> void:
	var people: Array[String] = []
	for marker: Dictionary in _info("church").markers(&"spawn"):
		people.append((marker["props"] as Dictionary).get("npc", "somebody else") as String)
	people.sort()
	var expected: Array[String] = [
		"npc.act1.calloway", "npc.act1.dunn", "npc.act1.haddad", "npc.millrace.pruitt"
	]
	assert_eq(people, expected)
	var trader: TraderDef = Content.registry(&"traders").get_def(&"trader.millrace.pruitt")
	assert_eq(trader.npc, &"npc.millrace.pruitt")
