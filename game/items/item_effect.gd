class_name ItemEffect
extends RefCounted
## What using an item does to the user. Features add effects in the `item_effects` slot.


## Whether it would change anything. An item is only used up when one of its effects would.
func can_apply(_user: Node, _amount: float) -> bool:
	return false


func apply(_user: Node, _amount: float) -> void:
	pass


## Applies every effect of an item that has a purpose now. Returns false when none has.
## Effects that no feature has registered yet do nothing.
static func apply_all(def: ItemDef, user: Node) -> bool:
	var applied: bool = false
	for use: Dictionary in def.use_effects:
		var entry: ExtensionEntry = Extensions.pick(
			&"item_effects", StringName(use["effect"] as String)
		)
		if entry == null:
			continue
		var effect: ItemEffect = entry.create() as ItemEffect
		var amount: float = use["amount"]
		if effect.can_apply(user, amount):
			effect.apply(user, amount)
			applied = true
	return applied
