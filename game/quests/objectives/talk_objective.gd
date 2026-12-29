extends QuestObjective
## Speak with someone.


func begin() -> void:
	StoryEvents.bus().npc_talked.connect(_on_npc_talked)


func end() -> void:
	StoryEvents.bus().npc_talked.disconnect(_on_npc_talked)


func _on_npc_talked(npc_id: StringName) -> void:
	if npc_id == text("npc"):
		add()
