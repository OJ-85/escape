extends GutTest
## The camera of the photo mode stays within what was on the screen.

const FULL: Vector2 = Vector2(1600, 900)
const MIDDLE: Vector2 = Vector2(500, -200)

var _view: PhotoView = null


func before_each() -> void:
	_view = PhotoView.create(MIDDLE, FULL)


func _assert_inside() -> void:
	var seen: Rect2 = Rect2(MIDDLE - FULL / 2.0, FULL).grow(0.1)
	var half: Vector2 = FULL / _view.zoom / 2.0
	for corner: Vector2 in [half, -half, Vector2(half.x, -half.y), Vector2(-half.x, half.y)]:
		assert_true(seen.has_point(_view.position() + corner.rotated(_view.tilt)), str(corner))


func test_the_whole_view_cannot_move() -> void:
	_view.pan(Vector2(3, 3))
	assert_eq(_view.position(), MIDDLE)
	_view.zoom_by(0.2)
	assert_eq(_view.zoom, 1.0)


func test_closer_can_move_up_to_the_edge() -> void:
	_view.zoom_by(2.0)
	_view.pan(Vector2(9, 0))
	assert_almost_eq(_view.position().x, MIDDLE.x + FULL.x / 4.0, 0.01)
	_assert_inside()
	_view.zoom_by(0.5)
	assert_eq(_view.position(), MIDDLE, "and comes back when it goes farther away")


func test_no_corner_leaves_the_view_at_any_tilt() -> void:
	for degrees: int in range(-30, 31, 5):
		_view.reset()
		_view.turn_to(deg_to_rad(degrees))
		_assert_inside()
		_view.zoom_by(1.7)
		_view.pan(Vector2(2, -2))
		_assert_inside()


func test_there_is_a_most() -> void:
	_view.zoom_by(100.0)
	assert_eq(_view.zoom, _view.most_zoom)


func test_pictures_do_not_replace_each_other() -> void:
	PhotoAlbum.folder = "user://photo_test_%d" % Time.get_ticks_usec()
	var picture: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	PhotoAlbum.keep(picture)
	PhotoAlbum.keep(picture)
	var kept: PackedStringArray = DirAccess.get_files_at(PhotoAlbum.folder)
	assert_eq(kept.size(), 2)
	for file: String in kept:
		DirAccess.remove_absolute(PhotoAlbum.folder.path_join(file))
	DirAccess.remove_absolute(PhotoAlbum.folder)
	PhotoAlbum.folder = ""
