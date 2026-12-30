class_name WeaponFacts
extends RefCounted
## What a weapon does and how worn it is, for the backpack. In the slot `item_facts`.


func facts(stack: ItemStack) -> PackedStringArray:
	var weapon: WeaponStack = WeaponStack.of(stack)
	if weapon == null:
		return []
	var lines: PackedStringArray = [_damage(weapon)]
	var condition: int = roundi(weapon.condition() * 100.0)
	lines.append(Localization.text(&"weapons.fact.condition", {"condition": condition}))
	if weapon.def.is_gun():
		var rounds: Dictionary = {"loaded": weapon.loaded(), "size": weapon.magazine()}
		lines.append(Localization.text(&"weapons.fact.rounds", rounds))
	return lines


func _damage(weapon: WeaponStack) -> String:
	if not weapon.def.is_gun():
		var moves: MeleeMoveset = CombatHands.moves_of(weapon.stack)
		var light: float = moves.number(MeleeMoveset.LIGHT, "damage") * weapon.power()
		return Localization.text(&"weapons.fact.damage", {"damage": roundi(light)})
	var values: Dictionary = {"damage": roundi(weapon.def.damage), "pellets": weapon.def.pellets}
	var key: StringName = (
		&"weapons.fact.pellets" if weapon.def.pellets > 1 else &"weapons.fact.damage"
	)
	return Localization.text(key, values)
