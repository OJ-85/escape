extends RefCounted
## Console commands of the items feature.


func _init() -> void:
	Debug.register(&"give", "give <item> [count]", "Give the player an item", _give)
	Debug.register(&"equip", "equip <item>", "Give the player an item and equip it", _equip)
	Debug.register(&"items", "items", "List every item ID", _items)
	Debug.register(
		&"inventory", "inventory [clear|container]", "Open or empty the inventory", _inventory
	)


func _give(words: PackedStringArray) -> String:
	var inventory: InventoryComponent = _player_inventory()
	if inventory == null or words.is_empty():
		return "Usage: give <item> [count], with a player in the world"
	var id: String = words[0] if words[0].begins_with("item.") else "item." + words[0]
	if not Content.items.has(StringName(id)):
		return "There is no %s" % id
	var count: int = maxi(words[1].to_int(), 1) if words.size() > 1 else 1
	var left: int = inventory.give(ItemStack.create(StringName(id), count))
	return "Gave %d %s" % [count - left, id]


func _equip(words: PackedStringArray) -> String:
	var reply: String = _give(words)
	var inventory: InventoryComponent = _player_inventory()
	if inventory == null or words.is_empty():
		return reply
	var id: StringName = StringName("item." + words[0].trim_prefix("item."))
	for index: int in inventory.backpack.size():
		var stack: ItemStack = inventory.backpack.at(index)
		if stack != null and stack.item_id == id:
			return "Equipped %s" % id if inventory.equip(inventory.backpack, index) else reply
	return reply


func _items(_words: PackedStringArray) -> String:
	return "\n".join(Content.items.ids())


func _inventory(words: PackedStringArray) -> String:
	var inventory: InventoryComponent = _player_inventory()
	if inventory == null:
		return "There is no player"
	if "clear" in words:
		for grid: ItemGrid in inventory.grids():
			grid.clear()
		return "Emptied the inventory"
	var screen: InventoryScreen = (
		Debug.get_tree().get_first_node_in_group(InventoryScreen.GROUP) as InventoryScreen
	)
	if screen == null:
		return "There is no inventory screen"
	screen.open(_any_storage() if "container" in words else null)
	return "Opened the inventory"


func _player_inventory() -> InventoryComponent:
	var player: Node = Debug.get_tree().get_first_node_in_group(Groups.PLAYER)
	return InventoryComponent.of(player) if player != null else null


func _any_storage() -> ItemStorage:
	for entity: Node in Debug.get_tree().get_nodes_in_group(Groups.ENTITY):
		if ItemStorage.of(entity) != null:
			return ItemStorage.of(entity)
	return null
