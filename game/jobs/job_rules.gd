extends StoryRule
## `job_offered` is true while a job is among today's and can be taken.


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var quest: StringName = id_in(args, "quest")
	if quest not in JobBoard.offers(JobBoard.faction_of(quest), GameClock.day()):
		return false
	return QuestLog.current(tree()).state_of(quest) == QuestLog.AVAILABLE
