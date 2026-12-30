extends ScenarioTest
## The player loots, equips, uses, drops and saves in the items sandbox.


func _inventory() -> InventoryComponent:
	return InventoryComponent.of(sandbox.player)


func _screen() -> InventoryScreen:
	return get_tree().get_first_node_in_group(InventoryScreen.GROUP) as InventoryScreen


func _entity(entity_name: String) -> Node:
	return sandbox.world.find_child(entity_name, true, false)


## Presses the focused control, as a keyboard or gamepad does.
func _accept(slot: ItemSlot) -> void:
	slot.grab_focus()
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"ui_accept"
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_physics_frames(2)


func _open_crate() -> ItemGrid:
	await walk_to(Vector2(84, 0))
	await press(&"interact")
	assert_true(_screen().visible, "searching the crate opens the screen")
	return ItemStorage.of(_entity("Crate")).grid


func test_player_loots_a_container_and_equips_a_weapon() -> void:
	await open_sandbox("items")
	var crate: ItemGrid = await _open_crate()
	assert_true(get_tree().paused)
	assert_eq(crate.count_of(&"item.pipe_wrench"), 1, "opening takes nothing")

	# The first slot has focus and holds the wrench. Lift it and put it in the hotbar.
	await _accept(_screen().slot_of(crate, 0))
	await _accept(_screen().slot_of(_inventory().hotbar, 0))
	assert_eq(_inventory().held().item_id, &"item.pipe_wrench")

	# Interact moves a whole stack.
	_screen().slot_of(crate, 1).grab_focus()
	await press(&"interact")
	assert_eq(_inventory().count_of(&"item.scrap"), 12)

	_screen().take_all()
	assert_true(crate.is_empty())
	await press(&"inventory")
	assert_false(_screen().visible)
	assert_false(get_tree().paused)

	# Interact equips when no container is open.
	await press(&"inventory")
	for index: int in _inventory().backpack.size():
		var stack: ItemStack = _inventory().backpack.at(index)
		if stack != null and stack.item_id == &"item.respirator":
			_screen().slot_of(_inventory().backpack, index).grab_focus()
	await press(&"interact")
	assert_eq(_inventory().worn(&"head").item_id, &"item.respirator")
	await press(&"pause")
	assert_false(_screen().visible)


func test_items_survive_saving_and_loading() -> void:
	await open_sandbox("items")
	assert_true(await walk_to(Vector2(-90, 0)))
	await press(&"interact")
	assert_eq(_inventory().count_of(&"item.bandage"), 2)
	assert_null(_entity("Bandages"))
	_inventory().equip(_inventory().backpack, 0)
	_inventory().drop(_inventory().hotbar, 0, 1)
	var crate: ItemGrid = ItemStorage.of(_entity("Crate")).grid
	crate.take(0)
	assert_true(Services.save.save_game(&"test"))

	crate.clear()
	await wait_physics_frames(2)
	await press(&"interact")
	assert_eq(_inventory().count_of(&"item.bandage"), 2, "the dropped one was picked up again")
	_inventory().hotbar.clear()
	assert_true(Services.save.load_game(&"test"))
	await wait_physics_frames(2)
	assert_eq(_inventory().held().item_id, &"item.bandage")
	assert_eq(_inventory().held().count, 1)
	assert_eq(crate.count_of(&"item.scrap"), 12)
	assert_eq(crate.count_of(&"item.pipe_wrench"), 0)
	await press(&"interact")
	assert_eq(_inventory().held().count, 2, "the dropped one is back on the ground")


func test_a_full_backpack_leaves_the_rest_on_the_ground() -> void:
	await open_sandbox("items")
	for _index: int in 24:
		_inventory().give(ItemStack.create(&"item.pipe_wrench"))
	await walk_to(Vector2(-90, 0))
	await press(&"interact")
	assert_eq((_entity("Bandages") as ItemPickup).stack.count, 2)
	_inventory().backpack.take(3)
	await press(&"interact")
	assert_eq(_inventory().count_of(&"item.bandage"), 2)


func test_hotbar_actions_select_and_use() -> void:
	await open_sandbox("items")
	_inventory().hotbar.add(ItemStack.create(&"item.claw_hammer"))
	_inventory().hotbar.add(ItemStack.create(&"item.bandage", 3))
	await press(&"hotbar_next")
	assert_eq(_inventory().held().item_id, &"item.bandage")
	await press(&"hotbar_previous")
	assert_eq(_inventory().held().item_id, &"item.claw_hammer")
	var health: HealthComponent = HealthComponent.of(sandbox.player)
	var info: DamageInfo = DamageInfo.new()
	info.amount = 90.0 / RunMode.current().damage_taken()
	health.apply_damage(info)
	await press(&"hotbar_2")
	assert_almost_eq(health.health, 10.0, 0.001, "the first press only selects")
	await press(&"hotbar_2")
	await press(&"attack_light")
	await press(&"quick_heal")
	assert_almost_eq(health.health, 70.0, 0.001)
	assert_null(_inventory().held())


func test_cancel_puts_a_lifted_stack_back_before_closing() -> void:
	await open_sandbox("items")
	_inventory().give(ItemStack.create(&"item.scrap", 9))
	await press(&"inventory")
	await _accept(_screen().slot_of(_inventory().backpack, 0))
	await press(&"ui_cancel")
	assert_true(_screen().visible)
	assert_eq(_inventory().backpack.at(0).count, 9)
	await press(&"ui_cancel")
	assert_false(_screen().visible)


func test_the_selection_goes_along_and_materials_are_stored_at_once() -> void:
	await open_sandbox("items")
	_inventory().give(ItemStack.create(&"item.pipe_wrench"))
	_inventory().give(ItemStack.create(&"item.scrap", 3))
	_inventory().give(ItemStack.create(&"item.bandage", 2))
	await press(&"inventory")
	await press(&"interact")
	var focused: ItemSlot = get_viewport().gui_get_focus_owner() as ItemSlot
	assert_eq(focused.grid, _inventory().hotbar, "with the wrench to the hand")
	await press(&"inventory")

	ItemStorage.of(_entity("Crate")).takes_materials = true
	var crate: ItemGrid = await _open_crate()
	_screen().store_materials()
	assert_eq(_inventory().count_of(&"item.scrap"), 0)
	assert_gte(crate.count_of(&"item.scrap"), 3)
	assert_eq(_inventory().count_of(&"item.bandage"), 2, "only what is for making things")


func test_a_tall_backpack_scrolls_and_keeps_its_buttons_in_view() -> void:
	await open_sandbox("items")
	_inventory().backpack.resize(6, 14)
	await press(&"inventory")
	await wait_process_frames(3)
	var view: Rect2 = _screen().get_global_rect()
	assert_true(view.encloses(_screen()._panel.get_global_rect()))
	_screen().slot_of(_inventory().backpack, 80).grab_focus()
	await wait_process_frames(3)
	var slot: ItemSlot = _screen().slot_of(_inventory().backpack, 80)
	assert_true(_screen()._scroll.get_global_rect().encloses(slot.get_global_rect()))
