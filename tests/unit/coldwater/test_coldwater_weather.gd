extends GutTest
## The sky over the valley: the same for a seed, never jumping, and with clear days in between.

const STEP_MINUTES: float = 10.0
const DAYS: int = 30


func before_each() -> void:
	Rng.seed_run(7)


func after_each() -> void:
	Rng.seed_run(0)


func test_the_same_run_has_the_same_sky() -> void:
	var before: Vector2 = ColdwaterWeather.sky_at(4321.0)
	Rng.stream(&"something_else").randf()
	assert_eq(ColdwaterWeather.sky_at(4321.0), before)
	Rng.seed_run(8)
	assert_ne(ColdwaterWeather.sky_at(4321.0), before)


func test_the_sky_changes_slowly_and_stays_in_range() -> void:
	var last: Vector2 = ColdwaterWeather.sky_at(0.0)
	var clear: int = 0
	var rainy: int = 0
	var steps: int = floori(DAYS * 1440.0 / STEP_MINUTES)
	for index: int in range(1, steps):
		var sky: Vector2 = ColdwaterWeather.sky_at(index * STEP_MINUTES)
		assert_between(sky.x, 0.0, 1.0)
		assert_between(sky.y, 0.0, 1.0)
		assert_lt(sky.distance_to(last), 0.12, "at step %d" % index)
		clear += int(sky.length() < 0.1)
		rainy += int(sky.y > 0.3)
		last = sky
	assert_between(clear / float(steps), 0.1, 0.6, "share of clear weather")
	assert_between(rainy / float(steps), 0.05, 0.4, "share of rain")


func test_dawn_is_foggier_than_noon() -> void:
	var dawn: float = 0.0
	var noon: float = 0.0
	GameClock.reset()
	var hours_to_dawn: float = fposmod(6.0 - GameClock.hour(), 24.0)
	var first_dawn: float = GameClock.total_minutes() + hours_to_dawn * 60.0
	for day: int in DAYS:
		dawn += ColdwaterWeather.sky_at(first_dawn + day * 1440.0).x
		noon += ColdwaterWeather.sky_at(first_dawn + day * 1440.0 + 360.0).x
	assert_gt(dawn, noon)


func test_it_knows_the_forest_from_the_road() -> void:
	var plan: RegionPlan = RegionGenerator.generate(RegionDef.find(&"region.coldwater"), 1)
	var fill: RegionFill = RegionFill.new(plan, 1)
	var forest: int = 0
	for y: int in range(0, fill.size.y, 5):
		for x: int in range(0, fill.size.x, 5):
			forest += int(ColdwaterWeather.is_forest(fill, Vector2i(x, y)))
	assert_gt(forest, 100)
	assert_false(ColdwaterWeather.is_forest(fill, -Vector2i.ONE), "outside the region")
	assert_false(ColdwaterWeather.is_forest(fill, fill.road_pieces[0].get_center()), "on a road")
