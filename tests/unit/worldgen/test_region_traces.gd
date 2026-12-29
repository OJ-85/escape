extends GutTest
## Own ground and what is left of what happened, in the five regions of the game.

const REGIONS: Array[StringName] = [
	&"region.millrace", &"region.brennock", &"region.stacks", &"region.coldwater", &"region.buffer"
]


func _fill(region: StringName, run_seed: int) -> RegionFill:
	return RegionFill.new(RegionGenerator.generate(RegionDef.find(region), run_seed), run_seed)


func _traces(fill: RegionFill) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for prop: Dictionary in fill.props:
		if (prop["asset"] as String).begins_with("sprite.traces."):
			found.append(prop)
	return found


func test_every_scene_is_drawn() -> void:
	var kinds: Dictionary = Content.tuning(&"traces").table("scenes")
	for kind: String in kinds:
		for scene: Dictionary in kinds[kind]:
			for thing: Array in scene["things"]:
				assert_true(Assets.has(StringName(RegionTraces.ASSET % thing[0])), str(thing[0]))


func test_every_region_shows_what_happened() -> void:
	for region: StringName in REGIONS:
		var fill: RegionFill = _fill(region, 5)
		var kinds: Dictionary[StringName, int] = {}
		for scene: Dictionary in fill.traces:
			var kind: StringName = scene["kind"]
			kinds[kind] = kinds.get(kind, 0) + 1
		gut.p("%s: %s" % [region, kinds])
		assert_gt(fill.traces.size(), 25, String(region))
		for kind: StringName in [&"open", &"door", &"wall", &"nest"]:
			assert_gt(kinds.get(kind, 0), 0, "%s has no trace of kind %s" % [region, kind])


func test_traces_lie_on_free_ground_and_never_in_homes_of_the_living() -> void:
	var quiet: Array = Content.tuning(&"traces").table("quiet")["tags"]
	for region: StringName in REGIONS:
		var fill: RegionFill = _fill(region, 6)
		for prop: Dictionary in _traces(fill):
			var cell: Vector2i = prop["cell"]
			assert_true(fill.is_walkable(cell), "%s lies in a wall at %s" % [prop["asset"], cell])
			for place: RegionPlace in fill.plan.places:
				if not place.area().has_point(cell):
					continue
				var info: RegionPlaceInfo = place.info()
				assert_false(info.things.has(cell - place.cell), "hides something at %s" % cell)
				for tag: String in quiet:
					assert_false(info.tags.has(tag), "%s in %s" % [prop["asset"], info.id])


func test_the_same_run_has_the_same_traces() -> void:
	var first: Array[Dictionary] = _traces(_fill(&"region.stacks", 9))
	assert_eq(first, _traces(_fill(&"region.stacks", 9)))
	assert_ne(first, _traces(_fill(&"region.stacks", 10)))


## Before each region had its own streets, this was 1 to 9 percent in four of the five.
func test_a_region_is_known_by_its_ground() -> void:
	for region: StringName in REGIONS:
		var fill: RegionFill = _fill(region, 5)
		var own: int = 0
		var all: int = 0
		var prefix: String = "tile.%s." % String(region).get_slice(".", 1)
		for index: int in fill.paint.size():
			if (
				fill.paint[index] != RegionFill.NO_TILE
				and fill.cells[index] != RegionFill.Cell.OUTSIDE
			):
				all += 1
				own += int(fill.paint_names[fill.paint[index]].begins_with(prefix))
		gut.p("%s: %d%% own ground" % [region, roundi(100.0 * own / all)])
		assert_gt(float(own) / all, 0.5, String(region))


func test_what_a_condition_changes_is_the_ground_of_the_region() -> void:
	var rules: Dictionary = {"tiles": {"tile.world.grass": "tile.world.dirt"}}
	RegionDef.new()._use_own_ground(rules, MapTiles.of("millrace"))
	assert_eq(rules, {"tiles": {"tile.millrace.grass": "tile.millrace.dirt"}})
