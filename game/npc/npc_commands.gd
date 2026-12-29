extends RefCounted
## Console commands of the npc feature.


func _init() -> void:
	Debug.register(&"npc", "npc <npc>", "Put a person beside the player", _npc)
	Debug.register(&"radio", "radio <dialogue>", "Send a radio message", _radio)


func _npc(words: PackedStringArray) -> String:
	var player: Node2D = Debug.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if words.is_empty() or player == null:
		return "\n".join(Content.registry(&"npcs").ids())
	var id: StringName = StringName("npc." + words[0].trim_prefix("npc."))
	if not Content.registry(&"npcs").has(id):
		return "There is no %s" % id
	var at: Vector2 = player.global_position + Vector2(48.0, 0.0)
	WorldRoot.current(Debug.get_tree()).spawn(Npc.create(id), at, LevelBody.level_of(player))
	return "%s is here" % id


func _radio(words: PackedStringArray) -> String:
	var radio: NpcRadio = NpcRadio.current(Debug.get_tree())
	if radio == null or words.is_empty():
		return "Usage: radio <dialogue>, in a world"
	radio.send(StringName("dialogue." + words[0].trim_prefix("dialogue.")))
	return "Sent"
