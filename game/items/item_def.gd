class_name ItemDef
extends ContentDef
## Something the player can carry, from content/items. See docs/features/items.md.

## Categories that can go in the hotbar and so be held in the hand.
const HOLDABLE: Array[StringName] = [&"weapon", &"throwable", &"tool", &"consumable"]

var name_key: StringName = &""
var desc_key: StringName = &""
var icon: StringName = &""
var category: StringName = &""
var stack_max: int = 1
## Barter value.
var value: float = 0.0
## The equipment slot it is worn in, or empty.
var equip_slot: StringName = &""
## What using it does: {"effect": <ID in the item_effects slot>, "amount": <number>}.
var use_effects: Array[Dictionary] = []
## What wearing it does, by the names of perk effects, and factors on tuning values.
var worn_effects: Dictionary = {}
var worn_tuning: Dictionary = {}
## For the light slot: factors on the player's torch, and what else is new about it.
var lamp: Dictionary = {}


static func of(stack: ItemStack) -> ItemDef:
	return Content.items.get_def(stack.item_id) as ItemDef if stack != null else null


func is_usable() -> bool:
	return not use_effects.is_empty()


func is_holdable() -> bool:
	return equip_slot == &"" and category in HOLDABLE


func can_drop() -> bool:
	return category != &"quest"
