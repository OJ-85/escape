extends QuestObjective
## Have a number of an item. Losing them again takes the progress back, putting one on does not.


func refresh() -> void:
	var carried: InventoryComponent = inventory()
	if carried != null:
		var item: StringName = text("item")
		set_count(carried.count_of(item) + carried.equipment.count_of(item))
