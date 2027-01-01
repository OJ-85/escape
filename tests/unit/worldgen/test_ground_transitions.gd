extends GutTest
## Art choices must not depend on the stream order, or change which cell can be walked on.


func test_the_whole_square_chooses_one_cut_even_across_the_origin() -> void:
	var seen: Dictionary[int, bool] = {}
	var changed: bool = false
	var grid: Vector2i = Vector2i(4, 12)
	for y: int in range(-4, 4):
		for x: int in range(-4, 4):
			var cell: Vector2i = Vector2i(x, y) * 4
			var start: Vector2i = MapTiles.pick_piece(grid, 3, cell, 31)
			assert_eq(start.x, 0)
			assert_true(start.y in [0, 4, 8])
			seen[start.y] = true
			if MapTiles.pick_piece(grid, 3, cell, 32) != start:
				changed = true
			for i: int in range(15, -1, -1):
				var offset: Vector2i = Vector2i(i % 4, i >> 2)
				assert_eq(MapTiles.pick_piece(grid, 3, cell + offset, 31), start + offset)
	assert_eq(seen.size(), 3)
	assert_true(changed)


func test_unvaried_rectangular_tiles_keep_their_scale() -> void:
	var grid: Vector2i = Vector2i(4, 2)
	assert_eq(MapTiles.pick_piece(grid, 1, Vector2i(15, 7), 12), Vector2i(3, 1))
	assert_eq(MapTiles.pick_piece(grid, 1, Vector2i(-1, -1), 12), Vector2i(3, 1))


func test_layout_numbers_do_not_move_with_the_number_of_cuts() -> void:
	var layers: PackedStringArray = []
	var table: PackedVector3Array = RegionGroundLook._layout(
		["tile.world.parking", "tile.world.grass", "tile.millrace.water"], layers
	)
	assert_eq(table.size(), RegionGroundLook.LARGEST)
	assert_eq(table[0], Vector3(0, 3, RegionGroundLook.Surface.STREET))
	assert_eq(table[1], Vector3(3, 2, RegionGroundLook.Surface.GRASS))
	assert_eq(table[2], Vector3(5, 1, RegionGroundLook.Surface.WATER))
	assert_eq(layers[2], "tile.world.parking_c")
	assert_eq(layers[4], "tile.world.grass_b")
	assert_eq(layers[5], "tile.millrace.water")
	for id: String in RegionGroundLook.JOINS:
		assert_true(Assets.has(StringName(id)))


func test_thresholds_keep_floors_out_of_the_ground_stack_and_leave_walls_alone() -> void:
	var plan: RegionPlan = RegionGenerator.generate(RegionDef.find(&"region.sandbox.town"), 1)
	var fill: RegionFill = RegionFill.new(plan, 1)
	var original: PackedByteArray = fill.cells.duplicate()
	fill.paint_names = [
		"tile.world.floor_lino", "tile.world.wall", "tile.world.grass", "tile.world.concrete"
	]
	fill.paint.fill(RegionFill.NO_TILE)
	for i: int in 4:
		fill.paint[i] = i
	var names: PackedStringArray = []
	var data: PackedByteArray = RegionGroundLook._picture(fill, names).get_data()
	assert_eq(data[0], RegionGroundLook.FLOOR)
	assert_eq(data[4], 0)
	assert_eq(data[8], 1)
	assert_eq(data[12], RegionGroundLook.BUILT + 2)
	assert_eq(data[16], 0)
	assert_eq(names.size(), 2)
	assert_eq(fill.cells, original)
