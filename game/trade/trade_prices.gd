class_name TradePrices
extends RefCounted
## What things are worth in barter. Points are whole numbers, so that the sums on the screen are
## exactly the sums that decide. There is no currency: points exist only while a deal is made.


## What one of a stack is worth to nobody in particular. Wear lowers it, mods and rounds add.
static func worth(stack: ItemStack) -> float:
	var value: float = ItemDef.of(stack).value
	var weapon: WeaponStack = WeaponStack.of(stack)
	if weapon != null:
		value *= lerpf(_tuning().number("broken_value"), 1.0, weapon.condition())
		for mod: WeaponModDef in weapon.mods():
			if mod != null:
				value += _value_of(WeaponModDef.item_of(mod.id))
		if weapon.loaded() > 0:
			value += _value_of(weapon.def.ammo) * weapon.loaded()
	return value * _tuning().number("points_per_value")


## Points that any trader asks for one of a stack.
static func ask(stack: ItemStack, price_factor: float) -> int:
	return maxi(ceili(worth(stack) * _tuning().number("ask") * price_factor), 1)


## Points that a trader gives for one of a stack. Zero when they do not take it. Never more than
## they would ask, so nothing can be sold back at a profit.
static func bid(trader: TraderDef, stack: ItemStack, price_factor: float) -> int:
	var item: ItemDef = ItemDef.of(stack)
	if not item.can_drop():
		return 0
	var points: float = worth(stack) * _tuning().number("bid") * trader.interest_in(item)
	return mini(floori(points), ask(stack, price_factor))


static func _value_of(item_id: StringName) -> float:
	return (Content.items.get_def(item_id) as ItemDef).value


static func _tuning() -> TuningTable:
	return Content.tuning(&"trade")
