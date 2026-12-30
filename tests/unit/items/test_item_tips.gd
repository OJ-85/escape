extends GutTest
## What the tooltip of a slot says about an item.

var _inventory: InventoryComponent = null


func before_each() -> void:
	var owner_of_it: Node2D = Node2D.new()
	owner_of_it.add_to_group(Groups.ENTITY)
	add_child_autofree(owner_of_it)
	_inventory = InventoryComponent.new()
	owner_of_it.add_child(_inventory)


func test_a_weapon_is_compared_with_the_one_in_the_hand() -> void:
	var bat: ItemStack = ItemStack.create(&"item.baseball_bat", 1)
	assert_null(ItemTips.rival_of(bat, _inventory))
	_inventory.select(1)
	_inventory.hotbar.add(ItemStack.create(&"item.pipe_wrench", 1))
	assert_eq(ItemTips.rival_of(bat, _inventory).item_id, &"item.pipe_wrench", "on the hotbar")
	assert_string_contains(ItemTips.lines_of(bat, _inventory)[0], "On the hotbar")
	_inventory.select(0)
	assert_string_contains(ItemTips.lines_of(bat, _inventory)[0], "In your hand")
	assert_null(ItemTips.rival_of(_inventory.held(), _inventory), "not with itself")


func test_clothes_are_compared_with_what_is_worn_there() -> void:
	var jacket: ItemStack = ItemStack.create(&"item.padded_jacket", 1)
	_inventory.equipment.add(jacket)
	var vest: ItemStack = ItemStack.create(&"item.kevlar_vest", 1)
	assert_eq(ItemTips.rival_of(vest, _inventory).item_id, &"item.padded_jacket")
	var helmet: ItemStack = ItemStack.create(&"item.riot_helmet", 1)
	assert_null(ItemTips.rival_of(helmet, _inventory))


func test_it_counts_what_is_carried_only_for_things_elsewhere() -> void:
	var there: ItemStack = ItemStack.create(&"item.water_bottle", 1)
	var said: String = Localization.text(&"items.tip.carried", {"count": 2})
	assert_does_not_have(ItemTips.lines_of(there, _inventory), said)
	_inventory.give(ItemStack.create(&"item.water_bottle", 2))
	assert_has(ItemTips.lines_of(there, _inventory), said)
	for index: int in _inventory.backpack.size():
		if _inventory.backpack.at(index) != null:
			var mine: ItemStack = _inventory.backpack.at(index)
			assert_does_not_have(ItemTips.lines_of(mine, _inventory), said)
