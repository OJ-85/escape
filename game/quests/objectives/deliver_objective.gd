extends QuestObjective
## Speak with someone while carrying what they want. The items are handed over at the end.


func begin() -> void:
	StoryEvents.bus().npc_talked.connect(_on_npc_talked)


func end() -> void:
	StoryEvents.bus().npc_talked.disconnect(_on_npc_talked)


func _on_npc_talked(npc_id: StringName) -> void:
	var carried: InventoryComponent = inventory()
	if npc_id == text("npc") and carried != null and carried.spend(text("item"), needed):
		var residents := NpcSystem.current(carried.get_tree())
		var receiver := residents.find(npc_id) if residents != null else null
		if receiver != null:
			receiver.activity.receive()
		set_count(needed)
