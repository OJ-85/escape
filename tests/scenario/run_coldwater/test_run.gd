extends RegionRunTest
## Sprinting across Coldwater Valley without gear costs health by day and is a gamble with death at
## night. The numbers were tuned over 20 seeds, see docs/features/worldgen.md. Three seeds are
## enough to notice when something takes the danger away.

const SEEDS: Array[int] = [1, 4, 11]


func test_a_sprint_costs_health_by_day_and_much_more_at_night() -> void:
	var by_day: float = await _mean(12.0)
	var at_night: float = await _mean(23.0)
	gut.p("health lost by day %.0f, at night %.0f" % [by_day, at_night])
	assert_between(by_day, 10.0, 60.0)
	assert_gt(at_night, 65.0)


func _mean(hour: float) -> float:
	var sum: float = 0.0
	for run_seed: int in SEEDS:
		sum += await cost_of_running(&"region.coldwater", run_seed, hour)
	return sum / SEEDS.size()
