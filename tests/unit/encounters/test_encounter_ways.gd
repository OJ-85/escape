extends GutTest
## The walkable area with a box cut out of it.


func _area(polygons: Array[PackedInt32Array], corners: PackedVector2Array) -> NavigationPolygon:
	var area: NavigationPolygon = NavigationPolygon.new()
	area.vertices = corners
	for polygon: PackedInt32Array in polygons:
		area.add_polygon(polygon)
	return area


## Two squares of 100 side by side.
func _two_squares() -> NavigationPolygon:
	return _area(
		[PackedInt32Array([0, 1, 4, 5]), PackedInt32Array([1, 2, 3, 4])],
		[
			Vector2(0, 0),
			Vector2(100, 0),
			Vector2(200, 0),
			Vector2(200, 100),
			Vector2(100, 100),
			Vector2(0, 100)
		]
	)


func _box(rect: Rect2, angle: float = 0.0) -> PackedVector2Array:
	var half: Vector2 = rect.size / 2.0
	var corners: PackedVector2Array = [
		-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)
	]
	return Transform2D(angle, rect.get_center()) * corners


func _size_of(area: NavigationPolygon) -> float:
	var result: float = 0.0
	for index: int in area.get_polygon_count():
		var numbers: PackedInt32Array = area.get_polygon(index)
		var twice: float = 0.0
		for corner: int in numbers.size():
			var a: Vector2 = area.vertices[numbers[corner]]
			var b: Vector2 = area.vertices[numbers[(corner + 1) % numbers.size()]]
			twice += a.cross(b)
		result += absf(twice) / 2.0
	return result


## Counts the groups of polygons that hang together by shared edges.
func _islands(area: NavigationPolygon) -> int:
	var edges: Dictionary[Vector2i, int] = {}
	var group: Array[int] = []
	for index: int in area.get_polygon_count():
		group.append(index)
	for index: int in area.get_polygon_count():
		var numbers: PackedInt32Array = area.get_polygon(index)
		for corner: int in numbers.size():
			var a: int = numbers[corner]
			var b: int = numbers[(corner + 1) % numbers.size()]
			var edge: Vector2i = Vector2i(mini(a, b), maxi(a, b))
			if edges.has(edge):
				var old: int = group[index]
				var joined: int = group[edges[edge]]
				for each: int in group.size():
					if group[each] == old:
						group[each] = joined
			edges[edge] = index
	var seen: Dictionary[int, bool] = {}
	for each: int in group:
		seen[each] = true
	return seen.size()


func test_nothing_changes_where_no_box_lies() -> void:
	var area: NavigationPolygon = _two_squares()
	assert_same(EncounterWays.carve(area, [_box(Rect2(300, 0, 50, 50))]), area)


func test_a_box_in_the_middle_leaves_a_way_all_around() -> void:
	var carved: NavigationPolygon = EncounterWays.carve(
		_two_squares(), [_box(Rect2(60, 30, 80, 40))]
	)
	assert_almost_eq(_size_of(carved), 20000.0 - 3200.0, 1.0)
	assert_eq(_islands(carved), 1)


func test_a_turned_box_leaves_a_way_all_around() -> void:
	var carved: NavigationPolygon = EncounterWays.carve(
		_two_squares(), [_box(Rect2(70, 35, 60, 30), deg_to_rad(20.0))]
	)
	assert_almost_eq(_size_of(carved), 20000.0 - 1800.0, 60.0)
	assert_eq(_islands(carved), 1)


func test_a_box_from_edge_to_edge_closes_the_way() -> void:
	var carved: NavigationPolygon = EncounterWays.carve(
		_two_squares(), [_box(Rect2(80, -10, 40, 120))]
	)
	assert_almost_eq(_size_of(carved), 16000.0, 1.0)
	assert_eq(_islands(carved), 2)


func test_two_boxes_are_both_cut_out() -> void:
	var carved: NavigationPolygon = EncounterWays.carve(
		_two_squares(), [_box(Rect2(20, 20, 40, 40)), _box(Rect2(140, 40, 40, 40))]
	)
	assert_almost_eq(_size_of(carved), 20000.0 - 3200.0, 1.0)
	assert_eq(_islands(carved), 1)
