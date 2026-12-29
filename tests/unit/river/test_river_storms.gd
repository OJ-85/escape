extends GutTest
## Storm nights are fixed by the seed of the run and never far away.


func after_all() -> void:
	Rng.seed_run(1)


func test_every_period_has_one_storm() -> void:
	var period: int = Content.tuning(&"river").integer("storm.period_days")
	for run_seed: int in [1, 7, 4242]:
		Rng.seed_run(run_seed)
		for index: int in 14:
			var storms: int = 0
			for offset: int in period:
				storms += int(RiverStorms.is_storm(index * period + offset + 1))
			assert_eq(storms, 1, "seed %d, period %d" % [run_seed, index])


func test_the_forecast_agrees_with_the_weather() -> void:
	Rng.seed_run(5)
	for day: int in range(1, 30):
		var days: int = RiverStorms.days_until(day)
		assert_between(days, 0, 4)
		assert_true(RiverStorms.is_storm(day + days))


func test_runs_differ() -> void:
	var seen: Dictionary[String, bool] = {}
	for run_seed: int in 12:
		Rng.seed_run(run_seed)
		var days: Array = range(1, 13).map(RiverStorms.is_storm)
		seen[str(days)] = true
	assert_gt(seen.size(), 3)
