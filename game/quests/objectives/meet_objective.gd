extends QuestObjective
## Make conditions true, such as a flag that a conversation sets or a level of trust.


func refresh() -> void:
	set_count(needed if StoryRules.all_met(data["when"] as Array) else 0)
