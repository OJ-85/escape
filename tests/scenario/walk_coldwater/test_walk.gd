extends RegionWalkTest


func test_everything_can_be_reached_on_foot(run_seed: int = use_parameters([1, 2, 3])) -> void:
	await walk_through(&"region.coldwater", run_seed)
