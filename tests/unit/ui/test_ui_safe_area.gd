extends GutTest
## Text at the bottom keeps clear of the touch buttons in both lower corners.

const SCREEN: Vector2 = Vector2(2000, 1000)


func after_each() -> void:
	UiSafeArea.cover(0.0, Vector2.ZERO)


func test_without_buttons_nothing_moves() -> void:
	var box: Rect2 = Rect2(500, 800, 1000, 60)
	assert_eq(UiSafeArea.clear_of_corners(box, SCREEN), box)


func test_a_long_line_goes_left_of_the_buttons() -> void:
	UiSafeArea.cover(0.0, Vector2(0.3, 0.5), Vector2(0.1, 0.2))
	var box: Rect2 = UiSafeArea.clear_of_corners(Rect2(500, 850, 1000, 60), SCREEN)
	assert_eq(box.position, Vector2(400, 850))


func test_and_above_the_ones_on_the_left() -> void:
	UiSafeArea.cover(0.0, Vector2(0.3, 0.5), Vector2(0.3, 0.2))
	var box: Rect2 = UiSafeArea.clear_of_corners(Rect2(500, 850, 1000, 60), SCREEN)
	assert_eq(box.position, Vector2(400, 740))


func test_without_room_it_goes_above_them_all() -> void:
	UiSafeArea.cover(0.0, Vector2(0.4, 0.5), Vector2(0.3, 0.2))
	var box: Rect2 = UiSafeArea.clear_of_corners(Rect2(100, 850, 1800, 60), SCREEN)
	assert_eq(box.end.y, 500.0)
