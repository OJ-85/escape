extends GutTest
## What an entity can do with its items.

var _entity: Node2D = null
var _inventory: InventoryComponent = null
var _health: HealthComponent = null


func before_each() -> void:
	Services.save.reset()
	_entity = ComponentFixture.entity()
	_health = HealthComponent.new()
	_entity.add_child(_health)
	_inventory = InventoryComponent.new()
	_entity.add_child(_inventory)
	add_child_autofree(_entity)


func _give(id: StringName, count: int = 1) -> int:
	return _inventory.give(ItemStack.create(id, count))


func test_sizes_come_from_the_tuning_file() -> void:
	assert_eq(_inventory.backpack.size(), 24)
	assert_eq(_inventory.hotbar.size(), 4)


func test_equipping_a_weapon_puts_it_in_the_hand_and_announces_it() -> void:
	watch_signals(Events.items)
	_give(&"item.pipe_wrench")
	assert_true(_inventory.equip(_inventory.backpack, 0))
	assert_eq(_inventory.held().item_id, &"item.pipe_wrench")
	assert_true(_inventory.backpack.is_empty())
	var expected: Array = [_entity, InventoryComponent.HAND, _inventory.held()]
	assert_signal_emitted_with_parameters(Events.items, "equipped", expected)
	_inventory.stow(_inventory.hotbar, _inventory.selected)
	assert_signal_emitted_with_parameters(
		Events.items, "equipped", [_entity, InventoryComponent.HAND, null]
	)


func test_equipping_with_a_full_hotbar_and_backpack_swaps_with_the_hand() -> void:
	for _index: int in 4:
		_give(&"item.claw_hammer")
		_inventory.equip(_inventory.backpack, 0)
	_give(&"item.fire_axe")
	while _inventory.backpack.first_empty() >= 0:
		_give(&"item.pipe_wrench")
	assert_true(_inventory.equip(_inventory.backpack, 0))
	assert_eq(_inventory.held().item_id, &"item.fire_axe")
	assert_eq(_inventory.backpack.at(0).item_id, &"item.claw_hammer")
	assert_false(_inventory.stow(_inventory.hotbar, 0), "the backpack is full")
	assert_eq(_give(&"item.fire_axe"), 1)


func test_worn_items_only_fit_their_slot() -> void:
	_give(&"item.respirator")
	_give(&"item.scrap")
	assert_true(_inventory.equip(_inventory.backpack, 0))
	assert_eq(_inventory.worn(&"head").item_id, &"item.respirator")
	assert_null(_inventory.worn(&"body"))
	assert_false(_inventory.equip(_inventory.backpack, 1), "scrap cannot be worn or held")
	assert_false(ItemGrid.move(_inventory.equipment, 0, _inventory.hotbar, 0))


func test_selecting_wraps_around_and_changes_the_hand() -> void:
	_give(&"item.claw_hammer")
	_inventory.equip(_inventory.backpack, 0)
	_inventory.select(-1)
	assert_eq(_inventory.selected, 3)
	assert_null(_inventory.held())
	_inventory.select(4)
	assert_eq(_inventory.held().item_id, &"item.claw_hammer")


func test_using_a_bandage_heals_and_uses_one_up() -> void:
	watch_signals(Events.items)
	_give(&"item.bandage", 2)
	assert_false(_inventory.use(_inventory.backpack, 0), "nothing to heal")
	assert_eq(_inventory.count_of(&"item.bandage"), 2)
	_health.apply_damage(_damage(50.0))
	assert_true(_inventory.use(_inventory.backpack, 0))
	assert_eq(_health.health, 70.0)
	assert_eq(_inventory.count_of(&"item.bandage"), 1)
	assert_signal_emit_count(Events.items, "used", 1)


func test_suppressant_lowers_viral_load() -> void:
	var meter: MeterComponent = MeterComponent.new()
	meter.id = MeterComponent.VIRAL_LOAD
	meter.value = 40.0
	_entity.add_child(meter)
	_give(&"item.suppressant")
	assert_true(_inventory.use(_inventory.backpack, 0))
	assert_eq(meter.value, 15.0)


func test_quick_heal_does_not_waste_a_strong_item() -> void:
	watch_signals(Events.ui)
	assert_false(_inventory.use_best_healing())
	assert_signal_emitted_with_parameters(Events.ui, "toast_requested", [&"items.no_healing", {}])
	_give(&"item.first_aid_kit")
	_give(&"item.bandage")
	_health.apply_damage(_damage(25.0))
	_inventory.use_best_healing()
	assert_eq(_inventory.count_of(&"item.bandage"), 0)
	_health.apply_damage(_damage(80.0))
	_inventory.use_best_healing()
	assert_eq(_inventory.count_of(&"item.first_aid_kit"), 0)


func test_picking_up_tops_up_the_hotbar_and_reports_a_full_backpack() -> void:
	watch_signals(Events.ui)
	watch_signals(Events.items)
	_give(&"item.bandage", 3)
	_inventory.equip(_inventory.backpack, 0)
	for _index: int in 24:
		_give(&"item.pipe_wrench")
	assert_eq(_inventory.pick_up(ItemStack.create(&"item.bandage", 4)), 2)
	assert_eq(_inventory.held().count, 5)
	assert_signal_emitted(Events.ui, "toast_requested")
	var taken: ItemStack = get_signal_parameters(Events.items, "picked_up")[1]
	assert_eq(taken.count, 2)
	_inventory.pick_up(ItemStack.create(&"item.scrap"))
	assert_signal_emit_count(Events.items, "picked_up", 1, "nothing was picked up")


func test_taking_from_a_container_leaves_what_does_not_fit() -> void:
	watch_signals(Events.items)
	var container: ItemGrid = ItemGrid.new(3, 1)
	container.add(ItemStack.create(&"item.scrap", 30))
	container.add(ItemStack.create(&"item.fire_axe"))
	for _index: int in 23:
		_give(&"item.pipe_wrench")
	_inventory.take_all_from(container)
	assert_eq(_inventory.count_of(&"item.scrap"), 20)
	assert_eq(container.count_of(&"item.scrap"), 10)
	assert_eq(container.count_of(&"item.fire_axe"), 1)
	assert_signal_emit_count(Events.items, "picked_up", 1)


func test_moving_out_of_a_container_by_hand_counts_as_picking_up() -> void:
	watch_signals(Events.items)
	var container: ItemGrid = ItemGrid.new(1, 1)
	container.add(ItemStack.create(&"item.bandage", 5))
	assert_true(_inventory.move(container, 0, _inventory.hotbar, 0, 2))
	var taken: ItemStack = get_signal_parameters(Events.items, "picked_up")[1]
	assert_eq(taken.count, 2)
	_inventory.move(_inventory.hotbar, 0, container, 0)
	assert_signal_emit_count(Events.items, "picked_up", 1)


func test_spending_is_all_or_nothing() -> void:
	_give(&"item.bandage", 2)
	_inventory.equip(_inventory.backpack, 0)
	_inventory.backpack.add(ItemStack.create(&"item.bandage", 1))
	assert_false(_inventory.spend(&"item.bandage", 4))
	assert_eq(_inventory.count_of(&"item.bandage"), 3)
	assert_true(_inventory.spend(&"item.bandage", 2))
	assert_eq(_inventory.held().count, 1, "the backpack pays first")


func _damage(amount: float) -> DamageInfo:
	var info: DamageInfo = DamageInfo.new()
	info.amount = amount
	return info
