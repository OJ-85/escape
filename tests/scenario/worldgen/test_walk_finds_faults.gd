extends RegionWalkTest
## The walk through a region has to notice a street that is blocked, also when the plan of the
## region knows nothing about it.


func test_the_walk_reaches_everything_in_the_town() -> void:
	await walk_through(&"region.sandbox.town", 3)


func test_the_walk_notices_a_place_that_is_fenced_in() -> void:
	await open_region(&"region.sandbox.town", 3)
	var bridge: RegionPlace = _plan.place(&"location.worldgen.bridge")
	var area: Rect2 = Rect2(bridge.area().grow(1))
	var fence: StaticBody2D = StaticBody2D.new()
	fence.collision_layer = Layers.bit(Layers.Category.SOLID, Layers.Level.STREET)
	var line: ConcavePolygonShape2D = ConcavePolygonShape2D.new()
	var corners: PackedVector2Array = [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y)
	]
	var segments: PackedVector2Array = []
	for index: int in corners.size():
		for corner: Vector2 in [corners[index], corners[(index + 1) % corners.size()]]:
			segments.append(_plan.def.corner() + corner * Units.PER_METRE)
	line.segments = segments
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = line
	fence.add_child(shape)
	sandbox.add_child(fence)
	var left: PackedStringArray = await visit_all()
	assert_string_contains(", ".join(left), "crossing worldgen.bridge")
