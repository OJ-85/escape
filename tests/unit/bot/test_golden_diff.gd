extends GutTest
## The parts of the screenshot check that need no screen.

const GoldenDiff = preload("res://tests/golden/_harness/golden_diff.gd")
const GoldenReport = preload("res://tests/golden/_harness/golden_report.gd")


func _plain() -> Image:
	var image: Image = Image.create_empty(20, 10, false, Image.FORMAT_RGB8)
	image.fill(Color.GRAY)
	return image


func test_equal_images_have_no_difference() -> void:
	var diff: GoldenDiff = GoldenDiff.new(_plain(), _plain())
	assert_eq(diff.changed, 0.0)
	assert_null(diff.image)
	assert_eq(diff.problem(0.0), "")


func test_a_change_is_measured_located_and_marked_in_red() -> void:
	var actual: Image = _plain()
	actual.fill_rect(Rect2i(3, 4, 5, 2), Color.WHITE)
	var diff: GoldenDiff = GoldenDiff.new(_plain(), actual)
	assert_almost_eq(diff.changed, 0.05, 0.0001)
	assert_eq(diff.area, Rect2i(3, 4, 5, 2))
	assert_eq(diff.image.get_pixel(3, 4), Color.RED)
	assert_ne(diff.image.get_pixel(2, 4), Color.RED)
	assert_eq(diff.problem(0.05), "")
	assert_string_contains(diff.problem(0.01), "5.00% of pixels changed, 1.00% allowed")


func test_small_shifts_in_colour_do_not_count() -> void:
	var actual: Image = _plain()
	actual.fill(Color.GRAY.lightened(0.05))
	assert_eq(GoldenDiff.new(_plain(), actual).changed, 0.0)


func test_another_size_is_always_a_problem() -> void:
	var small: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	assert_string_contains(GoldenDiff.new(_plain(), small).problem(1.0), "size is (4, 4)")


func test_the_report_shows_failures_with_their_images() -> void:
	var report: GoldenReport = GoldenReport.new()
	report.add("a.fine", "", 0.001)
	report.add("a.bad", "10 < 20", 0.5)
	var html: String = report.html()
	assert_string_contains(html, "1 of 2 screenshots changed")
	assert_string_contains(html, "10 &lt; 20")
	for kind: String in ["baseline", "actual", "diff"]:
		assert_string_contains(html, 'src="a.bad.%s.png"' % kind)
	assert_string_contains(html, "a.fine (0.100% changed)")
