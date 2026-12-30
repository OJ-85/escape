extends GutTest
## Nights on New Game Plus.


func after_each() -> void:
	ReplayService.current().set_plus(0)


func _budget() -> float:
	return NightConditions.create(12, &"region.brennock", 0.0, 0.0).budget()


func test_every_step_makes_the_nights_harder_and_then_it_stays() -> void:
	var service: ReplayService = ReplayService.current()
	var before: float = _budget()
	var last: float = before
	for step: int in range(1, Content.tuning(&"replay").integer("plus.last") + 1):
		service.set_plus(step)
		assert_gt(_budget(), last, "step %d" % step)
		last = _budget()
	service.set_plus(9)
	assert_eq(_budget(), last)
	service.set_plus(0)
	assert_almost_eq(_budget(), before, 0.001)


func test_a_step_adds_a_wave_and_goes_with_the_difficulty() -> void:
	var waves: Callable = func() -> int:
		return Content.tuning(&"director").integer("waves.first_night")
	var standard: int = waves.call()
	ReplayService.current().set_plus(1)
	assert_eq(waves.call(), standard + 1)
	RunMode.current().set_mode(&"harsh")
	assert_gt(waves.call() as int, standard + 1)
	RunMode.current().set_mode(RunMode.STANDARD)
	assert_eq(waves.call(), standard + 1)


func test_every_factor_names_a_number() -> void:
	for step: int in range(1, Content.tuning(&"replay").integer("plus.last") + 1):
		for path: String in ReplayService.factors_of(step):
			var table: TuningTable = Content.tuning(StringName(path.get_slice(".", 0)))
			assert_gt(table.number(path.substr(path.find(".") + 1)), 0.0, path)
