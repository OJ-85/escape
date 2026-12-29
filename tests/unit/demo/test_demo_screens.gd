extends GutTest
## The demo says at the end of a run that there is more, once, and then shows the summary.

const STORE: String = "store"


func after_each() -> void:
	Content.tuning(&"demo").clear_overrides()


func _ending(id: StringName) -> DemoEnding:
	var ending: DemoEnding = DemoEnding.new()
	ending.ending_setup(id)
	add_child_autofree(ending)
	return ending


func _buttons(screen: Node) -> Array[Node]:
	return screen.find_children("*", "Button", true, false)


func test_slides_then_the_full_game_then_the_summary() -> void:
	var ending: DemoEnding = _ending(&"act1")
	assert_not_null(ending.slides)
	assert_null(ending.more)
	ending.slides.closed.emit()
	assert_not_null(ending.more)
	assert_null(ending.summary)
	ending.more.close()
	assert_not_null(ending.summary)


func test_the_wishlist_button_waits_for_an_address() -> void:
	var screen: DemoMoreScreen = DemoMoreScreen.new()
	add_child_autofree(screen)
	assert_eq(_buttons(screen).size(), 1)
	Content.tuning(&"demo").override(STORE, {"url": "https://example.org"})
	var with_store: DemoMoreScreen = DemoMoreScreen.new()
	add_child_autofree(with_store)
	assert_eq(_buttons(with_store).size(), 2)


func test_the_menu_says_that_it_is_the_demo() -> void:
	var menu: DemoMenu = DemoMenu.new()
	add_child_autofree(menu)
	var labels: Array[Node] = menu.root.find_children("*", "Label", true, false)
	assert_true(labels.any(func(label: Label) -> bool: return label.text == "demo.badge"))
