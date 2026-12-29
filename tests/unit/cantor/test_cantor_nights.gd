extends GutTest
## The Cantor in the nights of the valley.


func test_nights_with_cantors_stay_inside_the_bands() -> void:
	var bands: Dictionary = Content.tuning(&"director").table("bands")
	var seen: int = 0
	for day: int in [20, 30]:
		var band: Array = (bands[str(day)] as Dictionary)["units"]
		for night_seed: int in 400:
			var random: RandomNumberGenerator = RandomNumberGenerator.new()
			random.seed = night_seed
			var plan: NightPlan = NightPlan.make(
				NightConditions.create(day, &"coldwater", night_seed % 100, 20.0), random
			)
			assert_between(plan.units(), int(band[0] as float), int(band[1] as float))
			for wave: Dictionary in plan.waves:
				var count: int = (wave["units"] as Dictionary).get("night_spawn.cantor", 0)
				assert_lte(count, 1, "one voice in a wave is enough")
				seen += count
	assert_gt(seen, 50)
