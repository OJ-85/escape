extends RefCounted
## Console commands of the crafting feature.


func _init() -> void:
	Debug.register(&"recipes", "recipes", "List every recipe ID", _recipes)
	Debug.register(&"learn", "learn <blueprint|all>", "Read a blueprint", _learn)
	Debug.register(&"materials", "materials <recipe>", "Give what a recipe needs", _materials)
	Debug.register(&"craft", "craft [workbench|stove]", "Open the crafting screen", _craft)
	Debug.register(&"bench", "bench <1-4>", "Set the tier of every loaded workbench", _bench)


func _recipes(_words: PackedStringArray) -> String:
	return "\n".join(Content.registry(RecipeDef.KIND).ids())


func _learn(words: PackedStringArray) -> String:
	var system: CraftingSystem = CraftingSystem.current(Debug.get_tree())
	var known: PackedStringArray = []
	for def: ContentDef in Content.items.with_tag(&"blueprint"):
		var short: String = String(def.id).trim_prefix("item.blueprint_")
		known.append(short)
		if system != null and not words.is_empty() and words[0] in [short, "all"]:
			system.learn(def.id)
	return "Blueprints: %s" % ", ".join(known)


func _materials(words: PackedStringArray) -> String:
	var id: StringName = StringName("recipe." + (words[0] if not words.is_empty() else ""))
	if not Content.registry(RecipeDef.KIND).has(id):
		return "Usage: materials <recipe>, see `recipes`"
	var costs: Dictionary[StringName, int] = RecipeDef.by_id(id).costs()
	for item: StringName in costs:
		Debug.execute("give %s %d" % [item, costs[item]])
	return "Gave the materials of %s" % id


func _craft(words: PackedStringArray) -> String:
	var system: CraftingSystem = CraftingSystem.current(Debug.get_tree())
	if system == null:
		return "There is no world"
	var kind: StringName = StringName(words[0]) if not words.is_empty() else CraftingStation.HAND
	for station: CraftingStation in system.all_stations():
		if station.kind == kind:
			CraftingLayer.current(Debug.get_tree()).open(station)
			return "Opened %s" % station.id
	return "There is no %s near" % kind


func _bench(words: PackedStringArray) -> String:
	var system: CraftingSystem = CraftingSystem.current(Debug.get_tree())
	if system == null or words.is_empty():
		return "Usage: bench <1-4>, in a world"
	var count: int = 0
	for station: CraftingStation in system.all_stations():
		if station.kind == CraftingStation.WORKBENCH:
			station.tier = clampi(words[0].to_int(), 1, CraftingStation.TIERS)
			station.changed.emit()
			count += 1
	return "%d workbenches changed" % count
