extends StoryRule
## The conditions that come with the quests feature.


func is_met(rule: StringName, args: Dictionary) -> bool:
	match rule:
		&"any":
			return (args["of"] as Array).any(StoryRules.is_met)
		&"item":
			var carried: InventoryComponent = inventory()
			return carried != null and carried.count_of(id_in(args, "item")) >= count_in(args)
		&"day":
			return is_between(GameClock.day(), args)
		&"phase":
			return GameClock.phase() == id_in(args, "phase")
		&"viral_load":
			var meter: MeterComponent = MeterComponent.of(player(), &"viral_load")
			return meter != null and is_between(meter.value, args)
		&"placed":
			var def: QuestDef = Content.quests.get_def(id_in(args, "quest")) as QuestDef
			return def.place_of(id_in(args, "objective")) == id_in(args, "at")
		&"reputation", &"standing":
			return _is_faction_met(rule, args)
	return _is_quest_met(rule, args)


func _is_faction_met(rule: StringName, args: Dictionary) -> bool:
	var factions: Factions = Factions.current(tree())
	if factions == null:
		return false
	var id: StringName = id_in(args, "faction")
	if rule == &"standing":
		return factions.is_at_least(id, id_in(args, "at_least"))
	return is_between(factions.reputation(id), args)


func _is_quest_met(rule: StringName, args: Dictionary) -> bool:
	var quests: QuestLog = QuestLog.current(tree())
	if quests == null:
		return false
	var id: StringName = id_in(args, "quest")
	match rule:
		&"flag":
			return quests.has_flag(id_in(args, "flag"))
		&"quest":
			return quests.state_of(id) == id_in(args, "state")
		&"stage":
			return quests.stage_of(id) == id_in(args, "stage")
		&"objective":
			return quests.is_objective_done(id, id_in(args, "objective"))
	push_error("Unknown condition %s" % rule)
	return false
