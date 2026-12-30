class_name GuideTips
extends RefCounted
## What an item is used for, in the tooltip of its slot. In the slot `item_tips`.

const MOST: int = 6


func tips(stack: ItemStack, tree: SceneTree) -> PackedStringArray:
	var lines: PackedStringArray = []
	var def: ItemDef = ItemDef.of(stack)
	var crafting: CraftingSystem = CraftingSystem.current(tree)
	if def.has_tag(&"blueprint") and crafting != null and crafting.has_read(def.id):
		lines.append(Localization.text(&"guide.tip.read"))
	var uses: PackedStringArray = GuideRecipes.uses_of(tree, def.id)
	if uses.is_empty():
		return lines
	var values: Dictionary = {"items": ", ".join(uses.slice(0, MOST)), "more": uses.size() - MOST}
	var key: StringName = &"guide.tip.uses_more" if uses.size() > MOST else &"guide.tip.uses"
	lines.append(Localization.text(key, values))
	return lines
