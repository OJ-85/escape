extends QuestObjective
## Make a number of an item.


func begin() -> void:
	Events.items.crafted.connect(_on_crafted)


func end() -> void:
	Events.items.crafted.disconnect(_on_crafted)


func _on_crafted(entity: Node, stack: ItemStack) -> void:
	if entity.is_in_group(Groups.PLAYER) and stack.item_id == text("item"):
		add(stack.count)
