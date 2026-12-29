extends QuestObjective
## Have a number of an item. Losing them again takes the progress back.


func refresh() -> void:
	var carried: InventoryComponent = inventory()
	if carried != null:
		set_count(carried.count_of(text("item")))
