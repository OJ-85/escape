class_name LootTable
extends ContentDef
## What a kind of container may hold, from content/loot. See docs/features/loot.md.

const NIGHT: StringName = &"night"
const COMMON: String = "common"

## Each is {"item": <ID>, "chance": 0 to 1, "min": <count>, "max": <count>, "tier": <name>,
## "condition": [<least>, <most>], "loaded": [<least>, <most>],
## "or": [<IDs>]}. Only `item` is needed. With `or` it is that item or one of those, each as
## likely as the others.
var rolls: Array[Dictionary] = []


## What is there at any hour. The same seed and container always give the same loot, in
## whatever order they are found. Behind a lock there is more of what is rare.
func roll(
	container_id: StringName, scarcity: float = 0.0, locked: bool = false
) -> Array[ItemStack]:
	var found: Array[ItemStack] = _draw(container_id, scarcity, false, locked)
	# Whoever spends a lockpick finds something.
	if found.is_empty() and locked:
		found.append(ItemStack.create(_pick(_likeliest(scarcity), container_id)))
	return found


## What is there only at night, on top of the rest.
func roll_night(container_id: StringName, scarcity: float = 0.0) -> Array[ItemStack]:
	return _draw(container_id, scarcity, true, false)


func has_night_rolls() -> bool:
	return rolls.any(is_night_only)


## Whether it may stand behind a lock: nothing in it is promised, belongs to a quest or comes
## with the night.
func can_be_locked() -> bool:
	return not rolls.is_empty() and rolls.all(_is_for_locks)


static func _is_for_locks(entry: Dictionary) -> bool:
	if not entry.has("chance") or is_night_only(entry):
		return false
	return items_of(entry).all(
		func(item: StringName) -> bool:
			return (Content.items.get_def(item) as ItemDef).category != &"quest"
	)


static func is_night_only(entry: Dictionary) -> bool:
	return entry.get("tier", COMMON) == String(NIGHT)


## How likely an entry is where things are this scarce. An entry without a chance is a promise,
## such as a key, so scarcity does not touch it.
static func chance_of(entry: Dictionary, scarcity: float, locked: bool = false) -> float:
	if not entry.has("chance"):
		return 1.0
	var tuning: TuningTable = Content.tuning(&"loot")
	var tier: String = entry.get("tier", COMMON)
	var loss: float = tuning.number("tier_loss.%s" % tier)
	var share: float = tuning.number("abundance") * (1.0 - scarcity * loss)
	if locked:
		share *= tuning.number("lock.contents.%s" % tier)
	return clampf((entry["chance"] as float) * share, 0.0, 1.0)


## From 0, nothing is missing, to 1. A region that is not listed is not scarce.
static func scarcity_of(region: String) -> float:
	return Content.tuning(&"loot").table("scarcity").get(region, 0.0) as float


## Items that no shared table holds. Some are meant to be crafted, bought or given.
static func items_not_found() -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(Content.items.ids())
	for def: ContentDef in Content.loot.all():
		if String(def.id).begins_with("loot.common."):
			for entry: Dictionary in (def as LootTable).rolls:
				for item: StringName in items_of(entry):
					result.erase(item)
	return result


## Everything an entry may turn out to be.
static func items_of(entry: Dictionary) -> Array[StringName]:
	var result: Array[StringName] = [StringName(entry["item"] as String)]
	for other: String in entry.get("or", []):
		result.append(StringName(other))
	return result


func _likeliest(scarcity: float) -> Dictionary:
	var best: Dictionary = rolls[0]
	for entry: Dictionary in rolls:
		if chance_of(entry, scarcity, true) > chance_of(best, scarcity, true):
			best = entry
	return best


func _draw(
	container_id: StringName, scarcity: float, at_night: bool, locked: bool
) -> Array[ItemStack]:
	var random: RandomNumberGenerator = Rng.fixed(&"loot", container_id)
	var found: Array[ItemStack] = []
	for entry: Dictionary in rolls:
		# Always drawn, so that changing one chance leaves the other rolls alone.
		var luck: float = random.randf()
		var least: int = int(entry.get("min", 1.0) as float)
		var most: int = maxi(int(entry.get("max", float(least)) as float), least)
		var count: int = random.randi_range(least, most)
		if is_night_only(entry) == at_night and luck < chance_of(entry, scarcity, locked):
			var item: StringName = _pick(entry, container_id)
			found.append(ItemStack.create(item, count, _state(entry, item, container_id)))
	return found


## Drawn apart from the rest, so that adding an alternative leaves the other rolls alone.
func _pick(entry: Dictionary, container_id: StringName) -> StringName:
	var items: Array[StringName] = items_of(entry)
	if items.size() == 1:
		return items[0]
	var random: RandomNumberGenerator = Rng.fixed(&"loot_or", "%s/%s" % [container_id, items[0]])
	return items[random.randi_range(0, items.size() - 1)]


## Weapons are found used, with whatever rounds were left. Drawn apart from the rest, for the
## same reason as above.
func _state(entry: Dictionary, item: StringName, container_id: StringName) -> Dictionary:
	if not entry.has("condition") and not entry.has("loaded"):
		return {}
	var weapon: WeaponStack = WeaponStack.of(ItemStack.create(item))
	if weapon == null:
		push_error("%s gives %s a condition, but it is not a weapon" % [id, item])
		return {}
	var random: RandomNumberGenerator = Rng.fixed(&"loot_state", "%s/%s" % [container_id, item])
	if entry.has("condition"):
		var limits: Array = entry["condition"]
		var share: float = random.randf_range(limits[0] as float, limits[1] as float)
		weapon.stack.state[WeaponStack.DURABILITY] = roundf(weapon.def.durability * share)
	if entry.has("loaded"):
		var limits: Array = entry["loaded"]
		weapon.set_loaded(random.randi_range(int(limits[0] as float), int(limits[1] as float)))
	return weapon.stack.state
