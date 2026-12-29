extends GutTest
## The sky of a region: the same for a seed, never jumping, and different from place to place.

const DAYS: int = 40
const STEP_MINUTES: float = 10.0
const REGIONS: Array[StringName] = [
	&"region.millrace", &"region.brennock", &"region.stacks", &"region.buffer"
]


func before_each() -> void:
	Rng.seed_run(5)


func after_each() -> void:
	Rng.seed_run(0)


func test_the_same_run_has_the_same_sky() -> void:
	var before: Vector3 = WeatherSky.at(&"region.brennock", 9000.0)
	Rng.stream(&"something_else").randf()
	assert_eq(WeatherSky.at(&"region.brennock", 9000.0), before)
	Rng.seed_run(6)
	assert_ne(WeatherSky.at(&"region.brennock", 9000.0), before)


func test_it_changes_slowly_and_stays_in_range() -> void:
	for region: StringName in REGIONS:
		var last: Vector3 = WeatherSky.at(region, 0.0)
		for index: int in range(1, floori(DAYS * 1440.0 / STEP_MINUTES)):
			var sky: Vector3 = WeatherSky.at(region, index * STEP_MINUTES)
			for amount: float in [sky.x, sky.y, sky.z]:
				if amount < 0.0 or amount > 1.0:
					fail_test("%s leaves the range at %d" % [region, index])
			if sky.distance_to(last) > 0.16:
				fail_test("%s jumps at step %d" % [region, index])
			last = sky
	pass_test("no jumps")


func test_every_region_has_its_own_weather() -> void:
	var ash: Dictionary[StringName, float] = {}
	var rain: Dictionary[StringName, float] = {}
	for region: StringName in REGIONS:
		var sum: Vector3 = Vector3.ZERO
		for hour: int in DAYS * 24:
			sum += WeatherSky.at(region, hour * 60.0)
		ash[region] = sum.z
		rain[region] = sum.y
	assert_eq(ash[&"region.millrace"], 0.0)
	assert_gt(ash[&"region.buffer"], ash[&"region.stacks"])
	assert_gt(rain[&"region.brennock"], rain[&"region.buffer"])


func test_the_first_day_in_millrace_is_clear() -> void:
	for hour: int in 24:
		assert_eq(WeatherSky.at(&"region.millrace", hour * 60.0), Vector3.ZERO)


func test_a_region_that_decides_itself_is_left_alone() -> void:
	assert_false(WeatherSky.has(&"region.coldwater"))
	assert_true(WeatherSky.has(&"region.millrace"))


func test_a_flash_ends_and_never_exceeds_full() -> void:
	assert_eq(WeatherLightning.stroke(-1.0), 0.0)
	assert_gt(WeatherLightning.stroke(0.16), 0.8)
	assert_lt(WeatherLightning.stroke(1.0), 0.01)
	for step: int in 100:
		assert_between(WeatherLightning.stroke(step * 0.01), 0.0, 1.0)
