class_name ItemFacts
extends RefCounted
## The numbers of an item that a player compares, in one line. Other features add to it with an
## entry in the slot `item_facts`: a script with `facts(stack: ItemStack) -> PackedStringArray`.

const SLOT: StringName = &"item_facts"
const APART: String = "    "


static func line_of(stack: ItemStack) -> String:
	if stack == null:
		return ""
	var facts: PackedStringArray = _own(ItemDef.of(stack))
	for entry: ExtensionEntry in Extensions.entries(SLOT):
		facts.append_array(entry.create().call(&"facts", stack) as PackedStringArray)
	return APART.join(facts)


static func _own(def: ItemDef) -> PackedStringArray:
	var facts: PackedStringArray = []
	for effect: Dictionary in def.use_effects:
		if effect["effect"] as String == "heal":
			var amount: int = roundi(effect["amount"] as float)
			facts.append(Localization.text(&"items.fact.heal", {"amount": amount}))
	var taken: float = def.worn_effects.get("damage_taken", 1.0)
	if taken < 1.0:
		var share: int = roundi((1.0 - taken) * 100.0)
		facts.append(Localization.text(&"items.fact.protection", {"share": share}))
	return facts
