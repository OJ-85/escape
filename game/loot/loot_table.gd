class_name LootTable
extends ContentDef
## What a kind of container may hold, from content/loot.

## Each is {"item": <ID>, "chance": 0 to 1, "min": <count>, "max": <count>}.
var rolls: Array[Dictionary] = []


## The same seed and container always give the same loot, in whatever order they are found.
func roll(container_id: StringName) -> Array[ItemStack]:
	var random: RandomNumberGenerator = Rng.fixed(&"loot", container_id)
	var found: Array[ItemStack] = []
	for entry: Dictionary in rolls:
		# Always drawn, so that changing one chance leaves the other rolls alone.
		var luck: float = random.randf()
		var least: int = int(entry.get("min", 1.0) as float)
		var most: int = maxi(int(entry.get("max", float(least)) as float), least)
		var count: int = random.randi_range(least, most)
		if luck < (entry.get("chance", 1.0) as float):
			found.append(ItemStack.create(StringName(entry["item"] as String), count))
	return found
