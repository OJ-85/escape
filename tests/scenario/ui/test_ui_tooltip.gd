extends ScenarioTest
## A tooltip opens beside what keeps the focus, stays on the screen and goes with any press.


func _slot(index: int) -> ItemSlot:
	var screen: InventoryScreen = (
		get_tree().get_first_node_in_group(InventoryScreen.GROUP) as InventoryScreen
	)
	return screen.slot_of(InventoryComponent.of(sandbox.player).backpack, index)


func _tip_of(slot: ItemSlot) -> UiTooltip:
	for child: Node in slot.get_children(true):
		if child is UiTooltip:
			return child as UiTooltip
	return null


func test_a_tooltip_waits_opens_and_closes() -> void:
	await open_sandbox("items")
	var inventory: InventoryComponent = InventoryComponent.of(sandbox.player)
	inventory.give(ItemStack.create(&"item.cloth", 4))
	inventory.give(ItemStack.create(&"item.wood", 4))
	await press(&"inventory")
	var tip: UiTooltip = _tip_of(_slot(0))
	_slot(0).grab_focus()
	await seconds(0.2)
	assert_false(tip.visible, "not while somebody is only passing")
	await seconds(1.0)
	assert_true(tip.visible)
	var screen: Rect2 = Rect2(Vector2.ZERO, tip.get_viewport_rect().size)
	assert_true(screen.encloses(tip.get_global_rect()), "all of it is on the screen")
	assert_false(tip.get_global_rect().intersects(_slot(0).get_global_rect()))
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_DPAD_RIGHT
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(3)
	assert_false(tip.visible)
	assert_true(_slot(1).has_focus())
	await seconds(1.0)
	assert_true(_tip_of(_slot(1)).visible, "a gamepad opens it too")
	UiService.current().use_keyboard()


func test_an_empty_slot_says_nothing() -> void:
	await open_sandbox("items")
	await press(&"inventory")
	_slot(5).grab_focus()
	await seconds(1.0)
	assert_false(_tip_of(_slot(5)).visible)
