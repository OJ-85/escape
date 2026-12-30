extends GutTest
## Which encounters come when, and whether there is room for them. Whole runs are simulated here
## without a world; tests/scenario/encounters/ sets every one of them up for real.

const REGIONS: Dictionary[int, StringName] = {
	1: &"millrace", 7: &"brennock", 14: &"stacks", 22: &"coldwater", 31: &"buffer"
}
const RUNS: int = 30
const DAYS: int = 40


func after_each() -> void:
	GameClock.reset()


func _all() -> Array[ContentDef]:
	return Content.registry(EncounterPicker.KIND).all()


func _region_on(day: int) -> StringName:
	var result: StringName = &""
	for first_day: int in REGIONS:
		if day >= first_day:
			result = REGIONS[first_day]
	return result


## Every encounter of one run, in order, for somebody who is on the road all day.
func _run(run_seed: int) -> Array[StringName]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = run_seed
	GameClock.reset()
	var picker: EncounterPicker = EncounterPicker.new()
	var result: Array[StringName] = []
	while GameClock.day() <= DAYS:
		var now: float = GameClock.total_minutes()
		if now >= picker.next_at:
			var def: EncounterDef = picker.choose(
				_region_on(GameClock.day()), now, random, _allows.bind(picker)
			)
			if def != null:
				picker.note(def, now, random)
				picker.met[def.id] = true
				result.append(def.id)
		GameClock.set_time(
			floori((now + 20.0) / 1440.0) + 1, fposmod(6.0 + (now + 20.0) / 60.0, 24.0)
		)
	return result


## Every answer counts as given, but whoever comes back must have been met before.
func _allows(def: EncounterDef, picker: EncounterPicker) -> bool:
	return def.when.all(
		func(rule: Dictionary) -> bool:
			return rule["if"] != "encounter_met" or EncounterRules.is_long_met(picker, rule)
	)


func test_each_region_has_its_own() -> void:
	for region: StringName in [&"millrace", &"brennock"]:
		var own: Array[ContentDef] = _all().filter(
			func(def: ContentDef) -> bool: return region in (def as EncounterDef).regions
		)
		assert_gte(own.size(), 8, region)
		var is_far: Callable = func(def: ContentDef) -> bool: return (def as EncounterDef).is_far()
		assert_true(own.any(is_far), "%s has one that is seen from far away" % region)
		var follows: Callable = func(def: ContentDef) -> bool:
			return not (def as EncounterDef).when.is_empty()
		assert_true(own.any(follows), "%s has one that follows from another" % region)


func test_every_encounter_can_occur() -> void:
	var seen: Dictionary[StringName, int] = {}
	for run_seed: int in RUNS:
		for id: StringName in _run(run_seed):
			seen[id] = seen.get(id, 0) + 1
	for def: ContentDef in _all():
		assert_gte(seen.get(def.id, 0), 5, "%s in %d runs" % [def.id, RUNS])


func test_a_run_does_not_repeat_itself() -> void:
	for run_seed: int in 5:
		var met: Array[StringName] = _run(run_seed)
		assert_between(met.size(), 40, 200, "encounters in %d days" % DAYS)
		for index: int in range(1, met.size()):
			assert_ne(met[index], met[index - 1])
		for def: ContentDef in _all():
			if (def as EncounterDef).once:
				assert_lte(met.count(def.id), 1, def.id)
	assert_eq(_run(3), _run(3), "the same seed gives the same run")


func test_hours_days_and_regions_are_kept() -> void:
	var def: EncounterDef = EncounterDef.new()
	def.regions = [&"stacks"]
	def.min_day = 4
	assert_false(def.is_open(3, &"stacks", 12.0))
	assert_true(def.is_open(4, &"stacks", 12.0))
	assert_false(def.is_open(4, &"stacks", 23.0))
	assert_false(def.is_open(40, &"millrace", 12.0))
	def.elsewhere_from_day = 20
	assert_true(def.is_open(20, &"millrace", 12.0))


func test_there_is_room_in_every_region() -> void:
	for file: String in DirAccess.get_files_at("res://content/regions"):
		var region: StringName = StringName(file.get_basename())
		var region_id: StringName = StringName("region.%s" % region)
		var plan: RegionPlan = RegionGenerator.generate(RegionDef.find(region_id), 1)
		var ground: EncounterGround = EncounterGround.new(RegionFill.new(plan, 1))
		var random: RandomNumberGenerator = RandomNumberGenerator.new()
		for each: ContentDef in _all():
			var def: EncounterDef = each as EncounterDef
			if not def.is_open(99, region, 12.0):
				continue
			var found: int = 0
			for place: RegionPlace in plan.places:
				var from: Vector2 = plan.cell_to_world(place.cell + place.info().exits[0])
				found += 0 if ground.find(def, from, Vector2.ZERO, random).is_empty() else 1
			var share: float = float(found) / plan.places.size()
			assert_gt(share, 0.6, "%s in %s" % [def.id, region])


func test_people_have_something_to_say() -> void:
	for each: ContentDef in _all():
		for piece: Dictionary in (each as EncounterDef).pieces:
			if not piece.has("person"):
				continue
			var talks: Array = Content.registry(DialogueDef.KIND).all().filter(
				func(def: DialogueDef) -> bool:
					return (
						def.npc == StringName(piece["person"] as String)
						and def.when[0]["encounter"] == String(each.id)
					)
			)
			assert_eq(talks.size(), 1, "%s in %s" % [piece["person"], each.id])


func test_a_picker_survives_json() -> void:
	var picker: EncounterPicker = EncounterPicker.new()
	picker.note(_all()[0] as EncounterDef, 500.0, RandomNumberGenerator.new())
	picker.met[_all()[0].id] = true
	var copy: EncounterPicker = EncounterPicker.new()
	copy.load_state(JSON.parse_string(JSON.stringify(picker.save_state())) as Dictionary)
	assert_eq_deep(copy.save_state(), picker.save_state())
