extends GutTest
## The budget of the siege, on a hundred nights of each difficulty.

const NIGHTS: int = 100
## Points and infected of a night that begins as early as it can.
const BANDS: Dictionary[StringName, Array] = {
	&"story": [23.0, 71.0, 10, 71],
	&"standard": [31.0, 98.0, 13, 98],
	&"harsh": [41.0, 130.0, 16, 130],
	&"one_life": [31.0, 98.0, 13, 98],
}


func after_each() -> void:
	RunMode.current().set_mode(RunMode.STANDARD)


func _night(index: int) -> SignalNight:
	var day: int = 8 + index % 45
	return SignalNight.on(NightConditions.create(day, &"brennock", index % 80, 20.0))


func _plan(index: int, from_minute: float = 0.0) -> NightPlan:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = index
	return _night(index).plan(random, from_minute)


func test_a_hundred_nights_stay_inside_the_band_of_each_difficulty() -> void:
	for mode: StringName in RunMode.MODES:
		RunMode.current().set_mode(mode)
		var band: Array = BANDS[mode]
		for index: int in NIGHTS:
			var plan: NightPlan = _plan(index)
			var what: String = "%s, night %d" % [mode, index]
			assert_between(plan.budget, band[0] as float, band[1] as float, what)
			assert_between(plan.units(), band[2] as int, band[3] as int, what)
			assert_lte(plan.spent(), plan.budget + 0.01, what + " never overspends")
			assert_eq(plan.events.size(), 0, what)


func test_an_early_escape_does_not_get_an_easy_night() -> void:
	var early: NightConditions = NightConditions.create(5, &"brennock")
	assert_gt(SignalNight.on(early).budget(), early.budget() * 1.5)
	assert_eq(SignalNight.on(early).day, Content.tuning(&"signal").integer("siege.least_day"))


func test_a_harder_difficulty_sends_more() -> void:
	var last: float = 0.0
	for mode: StringName in [&"story", &"standard", &"harsh"]:
		RunMode.current().set_mode(mode)
		assert_gt(_night(20).budget(), last, mode)
		last = _night(20).budget()


func test_the_waves_fit_into_what_is_left_of_the_dark() -> void:
	for from: float in [0.0, 60.0, 130.0]:
		for index: int in 20:
			for wave: Dictionary in _plan(index, from).waves:
				assert_between(wave["minute"] as float, from, SignalNight.dark_minutes())


func test_the_night_of_the_director_brings_nothing_itself() -> void:
	var quiet: NightPlan = SignalNight.quiet(NightConditions.create(30, &"brennock"))
	assert_eq(quiet.units(), 0)
	assert_eq(NightPlan.from_dict(quiet.to_dict()).units(), 0, "nor after a save")
