extends GutTest
## The picture that tells the shader of the open ground what lies where.


func test_edges_are_straight_only_where_built_ground_meets_no_other() -> void:
	# Grass on the left, then a pavement one cell wide, then the street.
	var size: Vector2i = Vector2i(4, 2)
	var street: int = RegionGroundLook.BUILT + 2
	var row: Array[int] = [1, RegionGroundLook.BUILT + 1, street, street]
	var data: PackedByteArray = []
	for red: int in row + row:
		data.append_array(PackedByteArray([red, 0, 0, 0]))
	RegionGroundLook._mark_built(data, size)
	assert_eq(data[1], 0, "the grass creeps over the pavement")
	assert_eq(data[5], 255, "the kerb towards the street is straight")
	assert_eq(data[9], 255)
