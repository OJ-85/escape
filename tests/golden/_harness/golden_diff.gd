extends RefCounted
## Compares a screenshot with its baseline.

## A pixel counts as different when any channel moves by more than this (0 to 1).
const PIXEL_THRESHOLD: float = 0.06

## The share of pixels that differ, from 0 to 1.
var changed: float = 0.0
## The smallest rectangle around every changed pixel.
var area: Rect2i = Rect2i()
## The baseline in dark grey with changed pixels in red, or null when nothing changed.
var image: Image = null

var _size_problem: String = ""


func _init(baseline: Image, actual: Image) -> void:
	if baseline.get_size() != actual.get_size():
		changed = 1.0
		_size_problem = "size is %s, not %s" % [actual.get_size(), baseline.get_size()]
		return
	baseline.convert(Image.FORMAT_RGB8)
	actual.convert(Image.FORMAT_RGB8)
	var a: PackedByteArray = baseline.get_data()
	var b: PackedByteArray = actual.get_data()
	# Most cases are identical, and looking at every pixel is slow.
	if a != b:
		_compare(a, b, actual.get_size())


## Returns "" when the difference is within the tolerance, a share of all pixels.
func problem(tolerance: float) -> String:
	if _size_problem != "" or changed <= tolerance:
		return _size_problem
	var numbers: Array = [changed * 100.0, tolerance * 100.0, area.size, area.position]
	return "%.2f%% of pixels changed, %.2f%% allowed, in an area of %s at %s" % numbers


func _compare(a: PackedByteArray, b: PackedByteArray, size: Vector2i) -> void:
	var limit: int = roundi(PIXEL_THRESHOLD * 255.0)
	var diff: PackedByteArray = PackedByteArray()
	diff.resize(a.size())
	var count: int = 0
	var first: Vector2i = size
	var last: Vector2i = -Vector2i.ONE
	for i: int in range(0, a.size(), 3):
		if (
			absi(a[i] - b[i]) > limit
			or absi(a[i + 1] - b[i + 1]) > limit
			or absi(a[i + 2] - b[i + 2]) > limit
		):
			count += 1
			diff[i] = 255
			var pixel: int = floori(i / 3.0)
			var at: Vector2i = Vector2i(pixel % size.x, floori(float(pixel) / size.x))
			first = first.min(at)
			last = last.max(at)
		else:
			var grey: int = roundi((a[i] + a[i + 1] + a[i + 2]) / 9.0)
			diff[i] = grey
			diff[i + 1] = grey
			diff[i + 2] = grey
	if count > 0:
		area = Rect2i(first, last - first + Vector2i.ONE)
		image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGB8, diff)
	changed = count / (a.size() / 3.0)
