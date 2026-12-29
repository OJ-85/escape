extends RefCounted
## Console commands of the trade feature.


func _init() -> void:
	Debug.register(&"stock", "stock [trader]", "List the traders, or what one has now", _stock)


func _stock(words: PackedStringArray) -> String:
	if words.is_empty():
		return "\n".join(Content.registry(TraderDef.KIND).ids())
	var id: String = _id_of(words)
	var desk: TradeDesk = TradeDesk.current(Debug.get_tree())
	if desk == null or not Content.registry(TraderDef.KIND).has(StringName(id)):
		return "There is no %s" % id
	var lines: PackedStringArray = []
	var grid: ItemGrid = desk.stock_of(StringName(id))
	for index: int in grid.size():
		var stack: ItemStack = grid.at(index)
		if stack != null:
			lines.append("%d %s" % [stack.count, stack.item_id])
	lines.append("Next delivery in %.1f hours" % desk.hours_to_delivery(StringName(id)))
	return "\n".join(lines)


func _id_of(words: PackedStringArray) -> String:
	return words[0] if words[0].begins_with("trader.") else "trader." + words[0]
