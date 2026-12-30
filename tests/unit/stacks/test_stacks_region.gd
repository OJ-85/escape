extends GutTest
## The rules of The Stacks: every run can be played, and has what the story counts on.

const SEEDS: int = 200
const REGION: StringName = &"region.stacks"
const PLACE: String = "location.stacks.%s"
const LANDMARKS: Array[String] = [
	"rail_tunnel",
	"spillway_gate",
	"ferry_dock",
	"refinery",
	"container_port",
	"campus",
	"rail_yard",
	"pilot_house",
	"signal_box",
	"substation",
	"cold_store",
	"grain_silos",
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


func _all_scenes() -> Array[RegionPlaceInfo]:
	var ids: Array = (_def().drawn["scenes"]["pool"] as Array).duplicate()
	for condition: Dictionary in _def().drawn["conditions"]:
		ids.append_array(condition["scenes"] as Array)
	var result: Array[RegionPlaceInfo] = []
	for id: String in ids:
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
		for place: String in LANDMARKS:
			assert_not_null(plan.place(StringName(PLACE % place)), place)
		var dock: RegionPlace = plan.place(StringName(PLACE % "ferry_dock"))
		var home: RegionPlace = plan.place(StringName(PLACE % "pilot_house"))
		assert_lte(RegionGenerator.blocks_between(dock.blocks, home.blocks), 2)


func test_it_has_the_content_the_plan_asks_for() -> void:
	var counts: Dictionary[StringName, int] = {}
	for info: RegionPlaceInfo in _all_places():
		for type: StringName in [&"hideout", &"den", &"start", &"crossing"]:
			counts[type] = counts.get(type, 0) + info.markers(type).size()
	assert_eq(_all_places().size(), 25)
	assert_eq(counts, {&"hideout": 2, &"den": 3, &"start": 1, &"crossing": 2})


func test_a_hideout_has_everything_a_home_needs() -> void:
	for place: String in ["pilot_house", "signal_box"]:
		for type: String in ["rest", "generator", "stash", "workbench", "stove", "escape_board"]:
			assert_eq(_info(place).markers(StringName(type)).size(), 1, "%s in %s" % [type, place])


func test_nobody_hostile_lives_at_the_dock() -> void:
	var people: Array[String] = []
	for marker: Dictionary in _info("ferry_dock").markers(&"spawn"):
		people.append((marker["props"] as Dictionary).get("npc", "somebody else") as String)
	people.sort()
	var expected: Array[String] = [
		"npc.main.brandt",
		"npc.main.kowal",
		"npc.stacks.mercer",
		"npc.stacks.ruiz",
		"npc.stacks.tam",
	]
	assert_eq(people, expected)
	var trader: TraderDef = Content.registry(&"traders").get_def(&"trader.stacks.mercer")
	assert_eq(trader.npc, &"npc.stacks.mercer")


func test_the_places_of_the_story_are_always_there() -> void:
	var found: Array[String] = []
	for place: String in LANDMARKS:
		for marker: Dictionary in _info(place).markers(&"marker"):
			found.append((marker["props"] as Dictionary)["id"] as String)
	for id: String in [
		"stacks.dock.hall",
		"stacks.yard.fuel",
		"stacks.campus.archive",
		"stacks.campus.lab",
		"stacks.crossing.gate",
		"stacks.pilot_house.radio",
		"stacks.signal_box.radio",
	]:
		assert_has(found, id)


func test_every_hazard_has_a_way_to_make_it_safe() -> void:
	for info: RegionPlaceInfo in _all_places() + _all_scenes():
		var valves: Array[String] = _values(info, &"gas_valve", "line")
		var switches: Array[String] = _values(info, &"power_switch", "circuit")
		for line: String in _values(info, &"gas_leak", "line"):
			assert_has(valves, line, "gas in %s" % info.id)
		for type: StringName in [&"live_floor", &"power_spark", &"power_shutter", &"crane"]:
			for circuit: String in _values(info, type, "circuit"):
				assert_has(switches, circuit, "%s in %s" % [type, info.id])


func _values(info: RegionPlaceInfo, type: StringName, key: String) -> Array[String]:
	var result: Array[String] = []
	for marker: Dictionary in info.markers(type):
		result.append((marker["props"] as Dictionary)[key] as String)
	return result
