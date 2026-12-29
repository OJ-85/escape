extends GutTest
## The arithmetic of a night: conditions, budget, waves and events.

const REGIONS: Dictionary[int, StringName] = {
	1: &"millrace", 7: &"brennock", 16: &"stacks", 24: &"coldwater", 31: &"buffer"
}


func _plan(day: int, night_seed: int = 1, heat: float = 30.0) -> NightPlan:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = night_seed
	return NightPlan.make(NightConditions.create(day, _region_on(day), heat, 20.0), random)


func _region_on(day: int) -> StringName:
	var result: StringName = &""
	for first_day: int in REGIONS:
		if day >= first_day:
			result = REGIONS[first_day]
	return result


func test_each_condition_raises_the_budget() -> void:
	var calm: float = NightConditions.create(5, &"millrace").budget()
	assert_gt(NightConditions.create(6, &"millrace").budget(), calm)
	assert_gt(NightConditions.create(5, &"stacks").budget(), calm)
	assert_gt(NightConditions.create(5, &"millrace", 50.0).budget(), calm)
	assert_gt(NightConditions.create(5, &"millrace", 0.0, 50.0).budget(), calm)


func test_the_budget_has_a_limit_and_an_unknown_region_a_default() -> void:
	var limit: float = Content.tuning(&"director").number("budget.maximum")
	assert_eq(NightConditions.create(500, &"buffer", 100.0, 100.0).budget(), limit)
	assert_eq(NightConditions.create(1, &"nowhere").region_factor(), 1.0)


func test_a_hundred_nights_stay_inside_the_bands() -> void:
	var bands: Dictionary = Content.tuning(&"director").table("bands")
	for day_text: String in bands:
		var band: Dictionary = bands[day_text]
		for night_seed: int in 100:
			var plan: NightPlan = _plan(day_text.to_int(), night_seed, float(night_seed))
			var what: String = "day %s seed %d" % [day_text, night_seed]
			_assert_in(plan.budget, band["budget"] as Array, what + " budget")
			_assert_in(float(plan.units()), band["units"] as Array, what + " units")
			assert_lte(plan.spent(), plan.budget + 0.01, what + " never overspends")
			assert_gt(plan.spent(), plan.budget * 0.8 - 1.0, what + " uses its budget")


func _assert_in(value: float, band: Array, what: String) -> void:
	assert_between(value, band[0] as float, band[1] as float, what)


func test_the_same_seed_gives_the_same_night() -> void:
	assert_eq(_plan(12, 5).to_dict(), _plan(12, 5).to_dict())
	assert_ne(_plan(12, 5).to_dict(), _plan(12, 6).to_dict())


func test_waves_come_in_order_and_during_the_night() -> void:
	var last: float = 0.0
	for wave: Dictionary in _plan(30).waves:
		assert_gt(wave["minute"] as float, last)
		last = wave["minute"]
	assert_lt(last, 7.0 * 60.0)


func test_only_what_is_open_appears() -> void:
	for night_seed: int in 30:
		for wave: Dictionary in _plan(1, night_seed).waves:
			assert_eq((wave["units"] as Dictionary).keys(), ["night_spawn.husk"])
	var def: NightContentDef = NightContentDef.new()
	def.min_day = 3
	def.regions = [&"brennock"]
	assert_false(def.is_open(2, &"brennock"))
	assert_true(def.is_open(3, &"brennock"))
	assert_false(def.is_open(30, &"millrace"))
	def.elsewhere_from_day = 10
	assert_false(def.is_open(9, &"millrace"))
	assert_true(def.is_open(10, &"millrace"))


func test_recent_events_do_not_repeat() -> void:
	var all: Array[StringName] = []
	for def: ContentDef in Content.registry(&"night_events").all():
		all.append(def.id)
	var conditions: NightConditions = NightConditions.create(30, &"brennock")
	assert_gt(NightPlan.make(conditions, RandomNumberGenerator.new()).events.size(), 0)
	assert_eq(NightPlan.make(conditions, RandomNumberGenerator.new(), all).events.size(), 0)


func test_a_plan_survives_json() -> void:
	var plan: NightPlan = _plan(20)
	var text: String = JSON.stringify(plan.to_dict())
	var copy: NightPlan = NightPlan.from_dict(JSON.parse_string(text) as Dictionary)
	assert_eq(copy.units(), plan.units())
	assert_almost_eq(copy.spent(), plan.spent(), 0.001)
	assert_eq(copy.conditions.region, plan.conditions.region)


func test_every_event_script_can_be_created() -> void:
	for def: ContentDef in Content.registry(&"night_events").all():
		assert_not_null((def as NightEventDef).create(), String(def.id))
