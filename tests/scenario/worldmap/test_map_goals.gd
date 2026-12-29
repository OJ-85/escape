extends RegionStoryTest
## The marks that quests, homes and dens leave on the map of the first region.


func _goals() -> Array[WorldMapGoals.Goal]:
	var plan: RegionPlan = WorldMapService.current().plan
	var homes: Array[Vector2] = WorldMapGoals.homes(HideoutSystem.current(get_tree()), plan)
	return WorldMapGoals.of(_quests, plan, homes)


func _goal_at(location_id: StringName) -> WorldMapGoals.Goal:
	for goal: WorldMapGoals.Goal in _goals():
		if goal.location_id == location_id:
			return goal
	return null


func test_the_map_shows_where_to_go() -> void:
	await _open(&"region.millrace")
	assert_true(_goal_at(&"location.millrace.line_depot").is_followed, "the radio is here")
	for _stage: int in 2:
		Debug.execute("quest finish quest.act1.band")
	await _bot.frames(5)
	assert_null(_goal_at(&"location.millrace.line_depot"), "done")
	assert_true(_goal_at(&"location.millrace.firehouse").is_followed)
	_quests.start(&"quest.companions.teo", true)
	var other: WorldMapGoals.Goal = _goal_at(&"location.millrace.strip_mall")
	assert_false(other.is_followed, "another quest has a mark of its own")


func test_the_map_shows_the_way_to_another_region() -> void:
	await _open(&"region.millrace")
	_quests.start(&"quest.paper.uniform", true)
	var plan: RegionPlan = WorldMapService.current().plan
	var crossing: StringName = WorldMapGoals.way_to(&"region.buffer", plan.def)
	assert_ne(crossing, &"")
	var gate: Vector2 = Vector2(plan.crossing_cell(crossing))
	assert_true(
		_goals().any(func(goal: WorldMapGoals.Goal) -> bool: return goal.area.has_point(gate))
	)


func test_the_map_shows_homes_and_dens() -> void:
	await _open(&"region.millrace")
	var plan: RegionPlan = WorldMapService.current().plan
	var home: RegionPlace = plan.place(&"location.millrace.firehouse")
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == home.location_id:
			await _put((node as MapLocation).markers(&"hideout")[0])
	Debug.execute("hideout claim")
	var homes: Array[Vector2] = WorldMapGoals.homes(HideoutSystem.current(get_tree()), plan)
	assert_eq(homes.size(), 1)
	assert_true(Rect2(home.area()).has_point(homes[0]))
	var dens: DenSystem = DenSystem.current(get_tree())
	assert_true(WorldMapGoals.dens(dens, plan).is_empty(), "not found yet")
	dens.state_of(&"den.millrace.clinic").is_visited = true
	assert_eq(
		WorldMapGoals.dens(dens, plan),
		{&"location.millrace.clinic": false} as Dictionary[StringName, bool]
	)
