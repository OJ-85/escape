extends StoryRule
## `job_first_reward` gives an item once in a run, for the first job of a sort that is done.


func apply(_rule: StringName, args: Dictionary) -> void:
	var quests: QuestLog = QuestLog.current(tree())
	var flag: StringName = id_in(args, "flag")
	if quests == null or quests.has_flag(flag):
		return
	quests.set_flag(flag)
	StoryRules.apply_all([{"do": "give_item", "item": args["item"]}])
