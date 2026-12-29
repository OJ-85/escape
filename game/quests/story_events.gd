class_name StoryEvents
extends RefCounted
## Quests, places and conversations: `Events.domain(&"story") as StoryEvents`.
## The state of a quest is announced on Events.progress.

@warning_ignore_start("unused_signal")
signal flag_changed(flag: StringName, value: bool)
signal stage_changed(quest_id: StringName, stage_id: StringName)
signal tracked_changed(quest_id: StringName)
## Someone used a place that a quest is about.
signal place_used(place_id: StringName, actor: Node)
signal conversation_started(dialogue_id: StringName)
signal conversation_ended(dialogue_id: StringName)
## The player has spoken with someone, and the conversation is over.
signal npc_talked(npc_id: StringName)
signal npc_died(npc_id: StringName)


static func bus() -> StoryEvents:
	return Events.domain(&"story") as StoryEvents
