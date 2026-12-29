class_name ItemStack
extends RefCounted
## A quantity of one item, with the state of this copy (durability, mods, loaded rounds).

var item_id: StringName = &""
var count: int = 1
## JSON-safe values only, because this is written to saves.
var state: Dictionary = {}


static func create(id: StringName, amount: int = 1, item_state: Dictionary = {}) -> ItemStack:
	var stack: ItemStack = ItemStack.new()
	stack.item_id = id
	stack.count = amount
	stack.state = item_state
	return stack


static func from_dict(data: Dictionary) -> ItemStack:
	return create(
		StringName(data["id"] as String),
		int(data["count"] as float),
		(data.get("state", {}) as Dictionary).duplicate(true)
	)


func to_dict() -> Dictionary:
	return {"id": String(item_id), "count": count, "state": state.duplicate(true)}


## Items merge only when their state is identical.
func can_merge(other: ItemStack) -> bool:
	return item_id == other.item_id and state == other.state
