extends GutTest

const FOLDER := "user://test_loading_art"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_clean()


func after_each() -> void:
	_clean()


func _clean() -> void:
	var record := UiBackdropJourney.new(FOLDER)
	if FileAccess.file_exists(record._path):
		DirAccess.remove_absolute(record._path)


func test_a_transfer_save_cannot_preview_the_other_side() -> void:
	var book := UiBackdropJourney.new(FOLDER)
	assert_eq(book.act(), 1)
	assert_eq(book.known(&"region.buffer", true), UiBackdropJourney.FIRST)
	assert_eq(book.known(&"region.buffer", false), &"region.buffer")
	assert_eq(book.act(), 1)
	book.arrive(&"region.stacks")
	assert_eq(book.act(), 2)
	assert_eq(book.known(&"region.stacks", true), &"region.stacks")
	assert_eq(book.known(&"region.coldwater", true), UiBackdropJourney.FIRST)
	book.arrive(&"region.buffer")
	book.arrive(UiBackdropJourney.FIRST)
	var reopened := UiBackdropJourney.new(FOLDER)
	assert_eq(reopened.act(), 3)
	assert_eq(reopened.known(&"region.buffer", true), &"region.buffer")
	assert_eq(reopened.known(&"region.sandbox.field", false), UiBackdropJourney.FIRST)


func test_place_and_picture_change_together_at_arrival() -> void:
	var screen := LoadingScreen.new()
	screen._journey = UiBackdropJourney.new(FOLDER)
	add_child_autofree(screen)
	for id: StringName in UiBackdropJourney.ACTS:
		screen._entered(id)
		assert_eq(screen._place.text, String(RegionDef.find(id).name_key))
		assert_same(screen._picture.texture, Assets.texture(UiBackdropJourney.picture(id)))
		assert_eq(screen._picture.texture.get_size(), Vector2(3840, 2160))
