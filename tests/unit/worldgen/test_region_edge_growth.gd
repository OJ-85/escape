extends GutTest
## Trees on the outermost cells of a region.


## A place close to the end of a cell can round up to the next one, which the last row does not
## have. Among this many trees it always happens.
func test_a_tree_at_the_far_end_of_the_last_row_stays_in_the_region() -> void:
	var def: RegionDef = Content.registry(&"regions").get_def(&"region.millrace") as RegionDef
	var fill: RegionFill = RegionFill.new(RegionGenerator.generate(def, 1), 1)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1
	var ground: RegionDrawnGround = RegionDrawnGround.new(fill, random)
	ground._find_struck()
	var last_row: PackedInt32Array = []
	for x: int in fill.size.x:
		last_row.append((fill.size.y - 1) * fill.size.x + x)
	var trees: float = 400000.0
	var growth: Array = [{"asset": "sprite.test", "per_hectare": trees * 10000.0 / last_row.size()}]
	RegionDrawnThings.new(ground, random)._grow_edge(growth, [last_row])
	assert_engine_error_count(0)
