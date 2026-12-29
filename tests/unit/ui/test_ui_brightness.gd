extends GutTest
## The question about the brightness comes once.


func before_each() -> void:
	DirAccess.remove_absolute(UiBrightnessScreen.ANSWERED)


func after_each() -> void:
	DirAccess.remove_absolute(UiBrightnessScreen.ANSWERED)


func test_it_is_due_until_it_was_closed_once() -> void:
	assert_true(UiBrightnessScreen.is_due())
	var screen: UiBrightnessScreen = UiBrightnessScreen.new()
	add_child_autofree(screen)
	screen.close()
	assert_false(UiBrightnessScreen.is_due())
