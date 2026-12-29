extends QuestObjective
## Kill infected, of one kind or of any, or one person. Only what the player killed counts,
## unless `by` is "anyone".

## Whom the player has hurt, by instance ID. Those who bleed to death die without an attacker.
var _hurt: Dictionary[int, bool] = {}


func begin() -> void:
	Events.combat.entity_died.connect(_on_entity_died)
	Events.combat.entity_damaged.connect(_on_entity_damaged)


func end() -> void:
	Events.combat.entity_died.disconnect(_on_entity_died)
	Events.combat.entity_damaged.disconnect(_on_entity_damaged)


func _on_entity_damaged(entity: Node, info: DamageInfo) -> void:
	if _is_by_player(info):
		_hurt[entity.get_instance_id()] = true


func _on_entity_died(entity: Node, info: DamageInfo) -> void:
	if data.get("by", "player") == "player" and not _is_by_player(info):
		if is_instance_valid(info.source) or not _hurt.has(entity.get_instance_id()):
			return
	if data.has("npc"):
		if entity.get(&"npc_id") == text("npc"):
			add()
		return
	# Infected have left their group by the time their death is announced.
	var kind: Variant = entity.get(&"def_id")
	if kind is StringName and Content.enemies.has(kind as StringName):
		if not data.has("enemy") or kind == text("enemy"):
			add()


## Traps and fire carry the player's team, even when they have no source.
func _is_by_player(info: DamageInfo) -> bool:
	if info.team == Groups.PLAYER:
		return true
	return is_instance_valid(info.source) and info.source.is_in_group(Groups.PLAYER)
