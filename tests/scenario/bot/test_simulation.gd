extends GutTest
## Balance numbers can be compared only if a seed always gives the same ones.


func after_each() -> void:
	Services.save.reset()


func test_a_seed_always_gives_the_same_days() -> void:
	var first: String = await _simulate(5)
	var again: String = await _simulate(5)
	var other: String = await _simulate(6)
	assert_eq(first, again)
	assert_ne(first, other)
	assert_eq(first.count("\n"), 4, "a header and three days")
	assert_string_contains(first, "night_fight.health_lost")


func _simulate(run_seed: int) -> String:
	var simulation: Simulation = Simulation.new()
	simulation.run_seed = run_seed
	await simulation.run(self, "infected/yard", 3)
	return SimTable.to_csv(simulation.rows)
