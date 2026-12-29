extends QuestObjective
## Kill infected, of one kind or of any, or one person. Only what the player killed counts,
## unless `by` is "anyone".


func begin() -> void:
	Events.combat.entity_died.connect(_on_entity_died)


func end() -> void:
	Events.combat.entity_died.disconnect(_on_entity_died)


func _on_entity_died(entity: Node, info: DamageInfo) -> void:
	if data.get("by", "player") == "player" and not _is_by_player(info):
		return
	if data.has("npc"):
		if entity.get(&"npc_id") == text("npc"):
			add()
	elif entity.is_in_group(Groups.INFECTED):
		if not data.has("enemy") or entity.get(&"def_id") == text("enemy"):
			add()


## Traps and fire carry the player's team, even when they have no source.
func _is_by_player(info: DamageInfo) -> bool:
	if info.team == Groups.PLAYER:
		return true
	return is_instance_valid(info.source) and info.source.is_in_group(Groups.PLAYER)
