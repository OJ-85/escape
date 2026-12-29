extends GutTest
## Which of the night visits come when, over many simulated runs. What each does is tested in
## tests/scenario/night_visits/.

const REGIONS: Dictionary[int, StringName] = {
	1: &"millrace", 7: &"brennock", 14: &"stacks", 22: &"coldwater", 31: &"buffer"
}
const FOLDER: String = "res://game/night_visits/"
const RUNS: int = 40
const DAYS: int = 40


func _ours() -> Array[NightEventDef]:
	var result: Array[NightEventDef] = []
	for each: ContentDef in Content.registry(&"night_events").all():
		if (each as NightEventDef).script_path.begins_with(FOLDER):
			result.append(each as NightEventDef)
	return result


func _region_on(day: int) -> StringName:
	var result: StringName = &""
	for first_day: int in REGIONS:
		if day >= first_day:
			result = REGIONS[first_day]
	return result


func _plan(day: int, night_seed: int, recent: Array[StringName] = []) -> NightPlan:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = night_seed
	return NightPlan.make(
		NightConditions.create(day, _region_on(day), float(night_seed % 100), 20.0), random, recent
	)


func test_there_are_fifteen_or_more() -> void:
	assert_gte(_ours().size(), 15)


func test_every_visit_can_occur() -> void:
	var seen: Dictionary[StringName, int] = {}
	for run: int in RUNS:
		var recent: Array[StringName] = []
		for day: int in range(1, DAYS + 1):
			var plan: NightPlan = _plan(day, run * 1000 + day, recent)
			recent.clear()
			for planned: Dictionary in plan.events:
				var id: StringName = StringName(planned["id"] as String)
				recent.append(id)
				seen[id] = (seen.get(id, 0) as int) + 1
	for def: NightEventDef in _ours():
		assert_gte(seen.get(def.id, 0) as int, 8, "%s in %d runs" % [def.id, RUNS])


## The director's own test looks at a hundred nights. More events mean more ways to miss a band.
func test_nights_stay_inside_the_bands() -> void:
	var bands: Dictionary = Content.tuning(&"director").table("bands")
	for day_text: String in bands:
		var band: Array = (bands[day_text] as Dictionary)["units"]
		var least: int = 10000
		var most: int = 0
		for night_seed: int in 400:
			var units: int = _plan(day_text.to_int(), night_seed).units()
			least = mini(least, units)
			most = maxi(most, units)
		assert_gte(float(least), band[0] as float, "fewest on day " + day_text)
		assert_lte(float(most), band[1] as float, "most on day " + day_text)
