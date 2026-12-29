extends StoryRule
## The conditions and effects of the Paper route, for its quests and conversations.

const PRODUCTS: Array[StringName] = [PaperDisguise.UNIFORM, &"item.paper_orders"]


func is_met(rule: StringName, args: Dictionary) -> bool:
	var disguise: PaperDisguise = PaperDisguise.current(tree())
	if disguise == null:
		return false
	match rule:
		&"disguised":
			return disguise.holds()
		&"paper_suspected":
			return disguise.is_suspected()
		&"paper_blood":
			var gives: StringName = id_in(args, "give")
			if gives == &"best":
				return PaperBlood.can_pass()
			return PaperBlood.passes(
				PaperBlood.judge(
					PaperBlood.load_of_player(), gives == &"sample", disguise.is_suspected()
				)
			)
	return false


func apply(rule: StringName, args: Dictionary) -> void:
	var disguise: PaperDisguise = PaperDisguise.current(tree())
	match rule:
		&"paper_suspicion":
			disguise.add(args["amount"] as float)
		&"paper_caught":
			disguise.blow()
		&"paper_kit":
			_move_kit(args["taken"] as bool)
		&"paper_leave_behind":
			_leave_behind()


## What was packed at the board, in the hands of the player for the last step.
func _move_kit(taken: bool) -> void:
	if inventory() == null:
		return
	PaperDisguise.undress(inventory())
	for item: StringName in PRODUCTS:
		inventory().spend(item, inventory().count_of(item))
		if not taken:
			StoryRules.apply_all([{"do": "give_item", "item": String(item)}])


## The sheet is good for one, unless Sayre wrote a crew into it.
func _leave_behind() -> void:
	var quests: QuestLog = QuestLog.current(tree())
	var companions: CompanionSystem = CompanionSystem.current(tree())
	if companions == null or quests.has_flag(PaperCheckpoint.CREW):
		return
	for state: CompanionState in companions.with_us():
		EscapeSystem.current(tree()).set_survivor(state.def.npc, false)
