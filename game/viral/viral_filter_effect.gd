extends ItemEffect
## Puts a new filter into the respirator that is worn, or else into the emptiest one carried.


func can_apply(user: Node, _amount: float) -> bool:
	return _mask(user) != null


func apply(user: Node, _amount: float) -> void:
	_mask(user).state.erase(ViralBreath.FILTER)


## Null when every respirator still has a new filter.
func _mask(user: Node) -> ItemStack:
	var inventory: InventoryComponent = InventoryComponent.of(user)
	if inventory == null:
		return null
	var worst: ItemStack = null
	for grid: ItemGrid in [inventory.equipment, inventory.hotbar, inventory.backpack]:
		for index: int in grid.size():
			var stack: ItemStack = grid.at(index)
			if stack == null or stack.item_id != ViralBreath.RESPIRATOR:
				continue
			var left: float = ViralBreath.filter_left(stack)
			if left < (ViralBreath.filter_left(worst) if worst != null else 1.0):
				worst = stack
		if worst != null and grid == inventory.equipment:
			break
	return worst
