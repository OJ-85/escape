extends GutTest
## The ground between the places: what stands on it and how it becomes map chunks.

const SEEDS: int = 12

var _plan: RegionPlan = null
var _fill: RegionFill = null


func _make(run_seed: int) -> void:
	_plan = RegionGenerator.generate(RegionDef.find(&"region.sandbox.town"), run_seed)
	_fill = RegionFill.new(_plan, run_seed)


func test_a_place_keeps_a_free_rim() -> void:
	for run_seed: int in SEEDS:
		_make(run_seed)
		for place: RegionPlace in _plan.places:
			var rim: Rect2i = place.area().grow(1).intersection(_plan.def.inner())
			for y: int in range(rim.position.y, rim.end.y):
				for x: int in range(rim.position.x, rim.end.x):
					var kind: RegionFill.Cell = _fill.cell_kind(Vector2i(x, y))
					if not place.area().has_point(Vector2i(x, y)) and kind != RegionFill.Cell.OPEN:
						fail_test("%s at %d, %d is %d" % [place.location_id, x, y, kind])
	pass_test("checked")


func test_a_closed_road_and_a_large_place_replace_the_road() -> void:
	for run_seed: int in SEEDS:
		_make(run_seed)
		var depot: RegionPlace = _plan.place(&"location.worldgen.depot")
		var area: Rect2i = _plan.def.block_area(depot.blocks)
		assert_ne(_fill.tile(area.position), RegionFill.ROAD)
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				assert_true(_fill.tile(Vector2i(x, y)) not in [RegionFill.ROAD, RegionFill.VERGE])
				if is_failing():
					return


func test_nothing_can_be_walked_on_outside_the_border() -> void:
	_make(4)
	var inner: Rect2i = _plan.def.inner()
	for y: int in _fill.size.y:
		for x: int in _fill.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if not inner.has_point(cell) and _fill.is_walkable(cell):
				fail_test("%s is walkable" % cell)
				return
	assert_eq(_fill.cell_kind(inner.position - Vector2i.ONE), RegionFill.Cell.SOLID)


func test_chunks_hold_the_whole_ground() -> void:
	_make(2)
	var ground: MapLocation = autofree(RegionGround.build(_fill))
	assert_eq(ground.location_id, &"location.sandbox.ground")
	assert_eq(ground.size_cells, _fill.size)
	var props: int = 0
	for part: MapPart in ground.parts:
		props += part.prop_cells.size()
		assert_eq(part.prop_cells.size(), part.prop_angles.size())
		_check_part(part)
	assert_eq(props, _fill.props.size())


func _check_part(part: MapPart) -> void:
	var low: PackedByteArray = []
	low.resize(MapPart.CELLS * MapPart.CELLS)
	for rect: Rect2 in MapPart.rects(part.low, 1.0):
		for y: int in range(int(rect.position.y), int(rect.end.y)):
			for x: int in range(int(rect.position.x), int(rect.end.x)):
				low[y * MapPart.CELLS + x] = 1
	for y: int in MapPart.CELLS:
		for x: int in MapPart.CELLS:
			var cell: Vector2i = part.chunk * MapPart.CELLS + Vector2i(x, y)
			if not Rect2i(Vector2i.ZERO, _fill.size).has_point(cell):
				continue
			var tile: int = _fill.tile(cell)
			var letter: int = part.ground[y].unicode_at(x)
			if tile == RegionFill.NO_TILE:
				if letter != MapPart.NO_TILE:
					fail_test("%s covers a place" % cell)
			elif part.palette[letter - MapPart.FIRST_TILE] != _fill.palette[tile]:
				fail_test("%s has the wrong tile" % cell)
			if (low[y * MapPart.CELLS + x] == 1) != (_fill.cell_kind(cell) == RegionFill.Cell.LOW):
				fail_test("%s has the wrong body" % cell)


func test_merging_covers_every_mark_once() -> void:
	var marks: PackedByteArray = [1, 1, 0, 1, 1, 1, 0, 0, 1, 1, 1, 1]
	assert_eq(
		RegionGround.merge(marks, 4),
		[Rect2i(0, 0, 2, 2), Rect2i(3, 0, 1, 1), Rect2i(0, 2, 4, 1)] as Array[Rect2i]
	)
