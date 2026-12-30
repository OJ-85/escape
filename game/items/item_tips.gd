class_name ItemTips
extends RefCounted
## What is worth knowing about an item beyond its text and numbers, for the tooltip of a slot.
## Other features add to it with an entry in the slot `item_tips`: a script with
## `tips(stack: ItemStack, tree: SceneTree) -> PackedStringArray`.

const SLOT: StringName = &"item_tips"
const WEAPON: StringName = &"weapon"


static func lines_of(stack: ItemStack, inventory: InventoryComponent) -> PackedStringArray:
	var lines: PackedStringArray = []
	if stack == null or inventory == null:
		return lines
	var other: ItemStack = rival_of(stack, inventory)
	if other != null:
		var key: StringName = &"items.tip.held" if other == inventory.held() else &"items.tip.worn"
		if ItemDef.of(other).equip_slot == &"" and other != inventory.held():
			key = &"items.tip.ready"
		var name: String = Localization.text(ItemDef.of(other).name_key)
		lines.append(Localization.text(key, {"item": name}))
		var facts: String = ItemFacts.line_of(other)
		if facts != "":
			lines.append(facts)
	if not _is_carried(stack, inventory):
		var count: int = inventory.count_of(stack.item_id)
		if count > 0:
			lines.append(Localization.text(&"items.tip.carried", {"count": count}))
	for entry: ExtensionEntry in Extensions.entries(SLOT):
		var more: Variant = entry.create().call(&"tips", stack, inventory.get_tree())
		lines.append_array(more as PackedStringArray)
	return lines


## What the player would put away for this item: the weapon in the hand or the first one within
## reach, or what is worn in the same place. Null if there is nothing or it is the item itself.
static func rival_of(stack: ItemStack, inventory: InventoryComponent) -> ItemStack:
	var def: ItemDef = ItemDef.of(stack)
	var rival: ItemStack = null
	if def.equip_slot != &"":
		rival = inventory.worn(def.equip_slot)
	elif def.category == WEAPON:
		rival = inventory.held()
		for index: int in inventory.hotbar.size():
			if rival == null or ItemDef.of(rival).category != WEAPON:
				rival = inventory.hotbar.at(index)
		if rival != null and ItemDef.of(rival).category != WEAPON:
			rival = null
	return null if rival == stack else rival


static func _is_carried(stack: ItemStack, inventory: InventoryComponent) -> bool:
	for grid: ItemGrid in inventory.grids():
		for index: int in grid.size():
			if grid.at(index) == stack:
				return true
	return false
