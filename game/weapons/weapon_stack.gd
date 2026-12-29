class_name WeaponStack
extends RefCounted
## One weapon as somebody owns it: its wear, the rounds in it and its mods. Everything is kept in
## the `state` of the ItemStack, so it is saved, dropped and traded along with the item.

const SLOTS: int = 2
const DURABILITY: String = "durability"
const LOADED: String = "loaded"
const MODS: String = "mods"

var stack: ItemStack = null
var def: WeaponDef = null


## Null when the stack is empty or not a weapon.
static func of(item: ItemStack) -> WeaponStack:
	var found: WeaponDef = WeaponDef.of(item)
	if found == null:
		return null
	var weapon: WeaponStack = WeaponStack.new()
	weapon.stack = item
	weapon.def = found
	return weapon


static func tuning() -> TuningTable:
	return Content.tuning(&"weapons")


# --- Wear


func durability() -> float:
	return stack.state.get(DURABILITY, def.durability) as float


## From 0, broken, to 1, new.
func condition() -> float:
	return clampf(durability() / def.durability, 0.0, 1.0)


func is_broken() -> bool:
	return durability() <= 0.0


## Wears it by a number of hits or shots. Acid and the like may use it too. Returns true when
## this broke it.
func wear(uses: float) -> bool:
	if is_broken() or uses <= 0.0:
		return false
	stack.state[DURABILITY] = maxf(durability() - uses * scale_of(&"wear_scale"), 0.0)
	return is_broken()


## Share of its damage that is left. A weapon is as good as new until it is quite worn.
func power() -> float:
	if is_broken():
		return tuning().number("wear.broken_damage")
	var from: float = tuning().number("wear.weakens_below")
	return lerpf(tuning().number("wear.worn_damage"), 1.0, minf(condition() / from, 1.0))


## Chance that a shot jams the gun.
func jam_chance() -> float:
	var from: float = tuning().number("wear.jams_below")
	return tuning().number("wear.jam_chance") * maxf(1.0 - condition() / from, 0.0)


## What it takes to make it new again, by item. Less for a weapon that is less worn.
func repair_cost() -> Dictionary[StringName, int]:
	var cost: Dictionary[StringName, int] = {}
	for id: String in def.repair:
		var amount: int = ceili((def.repair[id] as float) * (1.0 - condition()))
		if amount > 0:
			cost[StringName(id)] = amount
	return cost


## Pays for a repair out of an inventory. All or nothing.
func repair(inventory: InventoryComponent) -> bool:
	var cost: Dictionary[StringName, int] = repair_cost()
	if cost.is_empty():
		return false
	for id: StringName in cost:
		if inventory.count_of(id) < cost[id]:
			return false
	for id: StringName in cost:
		inventory.spend(id, cost[id])
	stack.state.erase(DURABILITY)
	return true


# --- Rounds


func loaded() -> int:
	return int(stack.state.get(LOADED, 0) as float)


## Rounds that fit in it, with its mods.
func magazine() -> int:
	return floori(def.magazine * scale_of(&"magazine_scale"))


func set_loaded(rounds: int) -> void:
	stack.state[LOADED] = clampi(rounds, 0, magazine())


# --- Mods


## The mod in each slot, or null.
func mods() -> Array[WeaponModDef]:
	var result: Array[WeaponModDef] = []
	var ids: Array = stack.state.get(MODS, [])
	for slot: int in SLOTS:
		var id: StringName = StringName(ids[slot] as String) if slot < ids.size() else &""
		var known: bool = id != &"" and Content.registry(&"weapon_mods").has(id)
		result.append(Content.registry(&"weapon_mods").get_def(id) if known else null)
	return result


## Whether a mod can go into a slot. The same mod does not work twice.
func accepts(mod: WeaponModDef) -> bool:
	if mod == null or not def.kind in mod.fits or mod in mods():
		return false
	# A gun that holds a single round gains nothing from a larger magazine.
	return mod.magazine_scale <= 1.0 or floori(def.magazine * mod.magazine_scale) > def.magazine


## Moves a mod from the inventory to a slot. One that was there goes back.
func fit(slot: int, mod: WeaponModDef, inventory: InventoryComponent) -> bool:
	if not accepts(mod) or inventory.count_of(WeaponModDef.item_of(mod.id)) < 1:
		return false
	if mods()[slot] != null and not remove(slot, inventory):
		return false
	inventory.spend(WeaponModDef.item_of(mod.id), 1)
	_set_mod(slot, mod.id)
	return true


## Puts the mod of a slot back into the inventory. False when there is no room for it.
func remove(slot: int, inventory: InventoryComponent) -> bool:
	var mod: WeaponModDef = mods()[slot]
	if mod == null or inventory.give(ItemStack.create(WeaponModDef.item_of(mod.id))) > 0:
		return false
	_set_mod(slot, &"")
	_unload(loaded() - magazine(), inventory)
	return true


## Rounds that no longer fit go back. Those without room in the backpack stay where they are.
func _unload(rounds: int, inventory: InventoryComponent) -> void:
	if rounds > 0:
		stack.state[LOADED] = magazine() + inventory.give(ItemStack.create(def.ammo, rounds))


## The product of one factor over all mods, such as &"noise_scale".
func scale_of(factor: StringName) -> float:
	var result: float = 1.0
	for mod: WeaponModDef in mods():
		if mod != null:
			result *= mod.get(factor) as float
	return result


func _set_mod(slot: int, id: StringName) -> void:
	var ids: Array = []
	for mod: WeaponModDef in mods():
		ids.append(String(mod.id) if mod != null else "")
	ids[slot] = String(id)
	stack.state[MODS] = ids
