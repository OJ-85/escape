extends QuestObjective
## Use an item, such as a dose of suppressant.


func begin() -> void:
	Events.items.used.connect(_on_used)


func end() -> void:
	Events.items.used.disconnect(_on_used)


func _on_used(entity: Node, stack: ItemStack) -> void:
	if entity.is_in_group(Groups.PLAYER) and stack.item_id == text("item"):
		add(stack.count)
