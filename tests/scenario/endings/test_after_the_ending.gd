extends EndingsFlowTest
## From the last page to the menu and into the next run, with the buttons a player presses.

const PRESSES: int = 60

var _screens: Array[StringName] = []


func before_each() -> void:
	super()
	_screens.clear()
	Events.ui.screen_opened.connect(_on_screen_opened)


func after_each() -> void:
	Events.ui.screen_opened.disconnect(_on_screen_opened)
	super()


func _on_screen_opened(screen: StringName) -> void:
	_screens.append(screen)


func _tap(action: StringName) -> void:
	for is_down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_down
		Input.parse_input_event(event)
		await wait_process_frames(2)


## Ends the run, and presses on until the menu is there.
func _end_run(ending: StringName) -> void:
	_screens.clear()
	Events.progress.ending_reached.emit(ending)
	await wait_process_frames(5)
	for _press: int in PRESSES:
		if GameFlow.state == GameFlow.State.MENU:
			break
		await _tap(&"ui_accept")
	await wait_process_frames(5)
	assert_true(get_tree().current_scene is UiMainMenu, "back in the menu after %s" % ending)


func _menu_entries() -> Array:
	var menu: UiMainMenu = get_tree().current_scene as UiMainMenu
	return menu.screen.find_children("*", "Button", true, false).map(
		func(button: Button) -> String: return button.text
	)


func test_the_first_escape_rolls_the_credits_and_unlocks_things_once() -> void:
	await _flow.new_game(SLOT, 5)
	await _end_run(&"under")
	assert_eq(
		_screens,
		(
			[&"ending_slides", &"ending_summary", &"credits", &"unlocks", &"main_menu"]
			as Array[StringName]
		)
	)
	assert_has(_menu_entries(), "ways_out.title")
	assert_eq(_record.mementos(), [&"under"] as Array[StringName])
	_record.next_memento = &"under"
	await _flow.new_game(SLOT, 6)
	assert_eq(StoryRule.inventory().count_of(&"item.headlamp"), 1, "it came along")
	await _end_run(&"under")
	assert_does_not_have(_screens, &"unlocks", "nothing is new the second time")
	assert_eq(_record.times(&"under"), 2)


func test_every_ending_leads_back_to_the_menu() -> void:
	for def: EndingDef in EndingDef.ways_out():
		await _flow.new_game(SLOT, 5)
		await _end_run(def.short_id())
		assert_eq(_screens.has(&"credits"), not def.resume, String(def.id))
		assert_eq(_record.times(def.short_id()), 1, String(def.id))


func test_an_ending_can_be_read_again_from_the_menu() -> void:
	await _flow.new_game(SLOT, 5)
	await _end_run(&"stay")
	assert_does_not_have(_screens, &"unlocks", "nobody got out")
	var menu: UiMainMenu = get_tree().current_scene as UiMainMenu
	menu.screen.push(WaysOutScreen.new())
	await wait_process_frames(2)
	await _tap(&"ui_accept")
	assert_eq(_screens.back(), &"ending_slides")
	await _tap(&"ui_cancel")
	assert_true(menu.screen.top() is WaysOutScreen, "back at the list")
