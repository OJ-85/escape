extends RefCounted
## Console commands of the loot feature.

const BESIDE: Vector2 = Vector2(40, 0)


func _init() -> void:
	Debug.register(
		&"loot", "loot [missing|table] [kind]", "List tables, or put a container down", _loot
	)


func _loot(words: PackedStringArray) -> String:
	if words.is_empty():
		return "\n".join(Content.loot.ids())
	if words[0] == "missing":
		return "\n".join(LootTable.items_not_found())
	var table: String = words[0] if words[0].begins_with("loot.") else "loot." + words[0]
	var player: Node2D = Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var world: WorldRoot = WorldRoot.current(Debug.get_tree())
	if not Content.loot.has(StringName(table)):
		return "There is no %s" % table
	if player == null or world == null:
		return "There is no player"
	var kind: String = words[1] if words.size() > 1 else "crate"
	var container: LootContainer = LootContainer.create(
		StringName(table), kind, Saveable.make_id("loot")
	)
	world.spawn(container, player.global_position + BESIDE, LevelBody.level_of(player))
	return "Put down %s" % table
