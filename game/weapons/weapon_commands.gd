extends RefCounted
## Console commands for the weapon in the player's hand.


func _init() -> void:
	Debug.register(&"weapon", "weapon", "Describe the weapon in the hand", _weapon)
	Debug.register(&"wear", "wear <0-100>", "Set the condition of the weapon", _wear)
	Debug.register(&"rounds", "rounds [number]", "Load the gun", _rounds)
	Debug.register(&"mod", "mod <mod|none> [slot]", "Fit a mod, or take all off", _mod)


func _weapon(_words: PackedStringArray) -> String:
	var hands: WeaponHands = _hands()
	if hands == null:
		return "There is no weapon in the hand"
	var mods: PackedStringArray = []
	for mod: WeaponModDef in hands.weapon.mods():
		mods.append(String(mod.id) if mod != null else "-")
	return (
		"%s, condition %d%%, loaded %d, mods %s"
		% [
			hands.weapon.def.id,
			roundi(hands.weapon.condition() * 100.0),
			hands.weapon.loaded(),
			" ".join(mods)
		]
	)


func _wear(words: PackedStringArray) -> String:
	var hands: WeaponHands = _hands()
	if hands == null or words.is_empty():
		return "Usage: wear <0-100>, with a weapon in the hand"
	var share: float = clampf(words[0].to_float() / 100.0, 0.0, 1.0)
	hands.weapon.stack.state[WeaponStack.DURABILITY] = hands.weapon.def.durability * share
	hands.refresh()
	return _weapon([])


func _rounds(words: PackedStringArray) -> String:
	var hands: WeaponHands = _hands()
	if hands == null or not hands.weapon.def.is_gun():
		return "There is no gun in the hand"
	hands.weapon.set_loaded(words[0].to_int() if words.size() > 0 else hands.weapon.def.magazine)
	hands.refresh()
	return _weapon([])


func _mod(words: PackedStringArray) -> String:
	var hands: WeaponHands = _hands()
	if hands == null or words.is_empty():
		return "Usage: mod <mod|none> [slot], with a weapon in the hand"
	if words[0] == "none":
		hands.weapon.stack.state.erase(WeaponStack.MODS)
		hands.refresh()
		return _weapon([])
	var mod: WeaponModDef = WeaponModDef.of_item(StringName("item." + words[0]))
	if not hands.weapon.accepts(mod):
		return "%s does not take %s" % [hands.weapon.def.id, words[0]]
	var inventory: InventoryComponent = InventoryComponent.of(hands)
	inventory.give(ItemStack.create(WeaponModDef.item_of(mod.id)))
	var slot: int = clampi(words[1].to_int() if words.size() > 1 else 0, 0, WeaponStack.SLOTS - 1)
	hands.weapon.fit(slot, mod, inventory)
	hands.refresh()
	return _weapon([])


## Null when nothing in the hand is a weapon.
func _hands() -> WeaponHands:
	var player: Node = Debug.get_tree().get_first_node_in_group(Groups.PLAYER)
	var hands: WeaponHands = WeaponHands.of(player) if player != null else null
	return hands if hands != null and hands.weapon != null else null
