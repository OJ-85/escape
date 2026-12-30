extends RegionWalkTest
## The seeds have one ground plan each: canal, circle and broadway.


func test_everything_can_be_reached_on_foot(run_seed: int = use_parameters([1, 2, 9])) -> void:
	await walk_through(&"region.brennock", run_seed)
