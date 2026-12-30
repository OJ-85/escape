extends GutTest
## Where encounters stand in a region with a drawn ground plan, tested with Millrace.


func test_they_stand_by_a_road_when_one_is_near() -> void:
	var plan: RegionPlan = RegionGenerator.generate(RegionDef.find(&"region.millrace"), 1)
	var ground: EncounterGround = EncounterGround.new(RegionFill.new(plan, 1))
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1
	var bus: EncounterDef = (
		Content.registry(EncounterPicker.KIND).get_def(&"encounter.late_bus") as EncounterDef
	)
	var found: int = 0
	var by_road: int = 0
	for piece: Rect2i in ground.fill.road_pieces:
		var around: Vector2 = plan.cell_to_world(piece.get_center())
		var place: Dictionary = ground.find(bus, around, Vector2.ZERO, random)
		if not place.is_empty():
			found += 1
			by_road += 1 if ground.is_by_a_road(plan.world_to_cell(place["at"] as Vector2)) else 0
	assert_gt(found, 10)
	assert_gt(by_road, found * 0.9)
