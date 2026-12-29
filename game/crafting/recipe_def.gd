class_name RecipeDef
extends ContentDef
## How to make an item, from content/recipes. See docs/features/crafting.md.

const KIND: StringName = &"recipes"

## What it makes, and how many.
var item: StringName = &""
var count: int = 1
## {"item": <ID>, "count": <number>} for each material.
var needs: Array[Dictionary] = []
## A kind of CraftingStation.
var station: StringName = &""
## The workbench it needs, from 1 to 4.
var tier: int = 1
## In-game minutes of work.
var minutes: float = 1.0
## The item that teaches it, or empty when everybody knows it.
var blueprint: StringName = &""


static func by_id(recipe_id: StringName) -> RecipeDef:
	return Content.registry(KIND).get_def(recipe_id) as RecipeDef


## Materials by item ID.
func costs() -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for need: Dictionary in needs:
		result[StringName(need["item"] as String)] = int(need["count"] as float)
	return result


## What it takes most of. Of two alike, the cheaper one.
func main_material() -> StringName:
	var spent: Dictionary[StringName, int] = costs()
	var main: StringName = &""
	for each: StringName in spent:
		var is_more: bool = main == &"" or spent[each] > spent[main]
		if is_more or spent[each] == spent[main] and _value_of(each) < _value_of(main):
			main = each
	return main


static func _value_of(material: StringName) -> float:
	return (Content.items.get_def(material) as ItemDef).value


func product() -> ItemStack:
	return ItemStack.create(item, count)


func item_def() -> ItemDef:
	return Content.items.get_def(item) as ItemDef
