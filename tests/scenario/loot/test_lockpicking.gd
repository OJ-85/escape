extends ScenarioTest
## The player picks the lock of the corner shop.

var _door: MapDoor = null
var _picking: LockpickSystem = null
var _inventory: InventoryComponent = null


func before_each() -> void:
	await open_sandbox("world/corner_shop")
	for enemy: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		enemy.queue_free()
	_picking = LockpickSystem.current(get_tree())
	_inventory = InventoryComponent.of(sandbox.player)
	for node: Node in sandbox.find_children("*", "MapDoor", true, false):
		if (node as MapDoor).is_locked:
			_door = node as MapDoor


func after_each() -> void:
	Settings.reset_to_default(LockpickSystem.TIMING)
	super()


func _start(lockpicks: int) -> void:
	_inventory.give(ItemStack.create(LockpickSystem.LOCKPICK, lockpicks))
	assert_true(await bot.use(_door), "reaches the door")


## Presses when the pointer is well inside the zone, or well outside.
func _press_when(inside: bool) -> void:
	var is_there: Callable = func() -> bool:
		var zone: Vector2 = _picking.attempt.zone()
		var middle: float = (zone.x + zone.y) / 2.0
		var off: float = absf(_picking.attempt.pointer() - middle)
		return off < 0.05 if inside else off > 0.2
	assert_true(await bot.wait_until(is_there, 5.0))
	await press(&"interact")


func test_good_timing_opens_the_door_for_free() -> void:
	await _start(1)
	assert_true(_picking.is_picking())
	assert_true(_door.is_locked, "the first press only starts it")
	for _pin: int in _picking.attempt.pins:
		await _press_when(true)
	assert_false(_picking.is_picking())
	assert_false(_door.is_locked)
	assert_false(_door.is_open, "the last press does not also open it")
	assert_eq(_inventory.count_of(LockpickSystem.LOCKPICK), 1)
	await press(&"interact")
	assert_true(_door.is_open)


func test_slips_break_lockpicks_until_none_are_left() -> void:
	await _start(2)
	for _slip: int in 2:
		await _press_when(false)
	assert_eq(_inventory.count_of(LockpickSystem.LOCKPICK), 1)
	assert_true(_picking.is_picking(), "goes on with the next one")
	for _slip: int in 2:
		await _press_when(false)
	assert_eq(_inventory.count_of(LockpickSystem.LOCKPICK), 0)
	assert_false(_picking.is_picking())
	assert_true(_door.is_locked)
	assert_true(_door.interactable.enabled)


func test_being_hurt_or_walking_away_ends_it() -> void:
	await _start(2)
	HealthComponent.of(sandbox.player).apply_damage(DamageInfo.create(1.0, DamageInfo.BLUNT))
	assert_false(_picking.is_picking())
	await wait_physics_frames(3)
	await press(&"interact")
	assert_true(_picking.is_picking())
	var before: Vector2 = sandbox.player.global_position
	bot.steer(before - _door.global_position)
	await seconds(0.6)
	bot.steer(Vector2.ZERO)
	assert_false(_picking.is_picking())
	assert_eq(_inventory.count_of(LockpickSystem.LOCKPICK), 2)


func test_without_the_timing_it_opens_by_itself() -> void:
	Settings.set_value(LockpickSystem.TIMING, false)
	await _start(1)
	var is_done: Callable = func() -> bool: return not _picking.is_picking()
	assert_true(await bot.wait_until(is_done, 6.0))
	assert_false(_door.is_locked)
	assert_eq(_inventory.count_of(LockpickSystem.LOCKPICK), 0)


func test_a_locked_container_opens_with_a_lockpick_only() -> void:
	var box: LootContainer = LootContainer.create(&"loot.common.office", "safe", &"test.safe")
	sandbox.world.spawn(box, sandbox.player.global_position + Vector2(48, 0), Layers.Level.STREET)
	box.is_locked = true
	box.load_state(box.save_state())
	watch_signals(Events.ui)
	assert_true(await bot.use(box))
	assert_false(_picking.is_picking())
	assert_signal_emitted_with_parameters(
		Events.ui, "toast_requested", [&"loot.lock.needs_pick", {}]
	)
	_inventory.give(ItemStack.create(LockpickSystem.LOCKPICK, 1))
	await wait_physics_frames(3)
	await press(&"interact")
	assert_true(_picking.is_picking())
	for _pin: int in _picking.attempt.pins:
		await _press_when(true)
	assert_false(box.is_locked)
	assert_false(box.is_opened, "it still has to be searched")
	await wait_physics_frames(3)
	await hold(&"interact", 3.5)
	assert_true(box.is_opened)
	assert_eq(_inventory.count_of(LockpickSystem.LOCKPICK), 1)
