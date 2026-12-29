extends ScenarioTest
## The player repairs a weapon and changes its mods on the workbench page.


func _inventory() -> InventoryComponent:
	return InventoryComponent.of(sandbox.player)


func _pistol() -> WeaponStack:
	return WeaponHands.of(sandbox.player).weapon


func _button(text: String) -> Button:
	for node: Node in sandbox.find_children("*", "Button", true, false):
		if (node as Button).text.begins_with(text) and not node.is_queued_for_deletion():
			return node as Button
	return null


func _press(text: String) -> void:
	var button: Button = _button(text)
	assert_not_null(button, text)
	if button == null:
		return
	assert_false(button.disabled, text)
	button.grab_focus()
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"ui_accept"
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_physics_frames(3)


func test_the_page_is_offered_to_the_workbench() -> void:
	var entry: ExtensionEntry = Extensions.pick(&"workbench_panels", &"weapons")
	assert_not_null(entry)
	assert_true(Localization.has_key(StringName(entry.params["title_key"] as String)))


func test_a_repair_uses_the_materials() -> void:
	await open_sandbox("weapons/bench")
	assert_almost_eq(_pistol().condition(), 0.35, 0.01)
	await _press("Repair")
	assert_eq(_pistol().condition(), 1.0)
	assert_eq(_inventory().count_of(&"item.scrap"), 2)
	assert_eq(_inventory().count_of(&"item.tape"), 0)
	assert_true(_button("As good as new").disabled)


func test_a_repair_that_is_too_expensive_is_not_offered() -> void:
	await open_sandbox("weapons/bench")
	_inventory().spend(&"item.tape", 1)
	(sandbox.find_children("*", "WeaponBenchPanel", true, false)[0] as WeaponBenchPanel).refresh()
	assert_true(_button("Repair").disabled)


func test_mods_come_off_one_weapon_and_go_on_another() -> void:
	await open_sandbox("weapons/bench")
	await _press("Take off UV strip")
	assert_null(_pistol().mods()[0])
	assert_eq(_inventory().count_of(&"item.uv_strip"), 1)
	assert_not_null(get_viewport().gui_get_focus_owner(), "a gamepad still has the focus")
	assert_null(_button("Fit Shock coil"), "it does not fit a pistol")
	await _press("Baseball bat")
	await _press("Fit Shock coil")
	await _press("Fit UV strip")
	assert_true(_button("Fit Burn wrap").disabled, "both slots are full")
	assert_eq(_inventory().count_of(&"item.uv_strip"), 0)
