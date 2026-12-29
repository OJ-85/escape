extends StoryRule
## What conversations, quests and routes can ask of companions and tell them.


func is_met(rule: StringName, args: Dictionary) -> bool:
	var companions: CompanionSystem = CompanionSystem.current(tree())
	if companions == null:
		return false
	match rule:
		&"companions":
			return is_between(companions.with_us().size(), args)
		&"companion_skill":
			return companions.has_skill(id_in(args, "skill"))
		&"has_home":
			return companions.household.exists()
	var state: CompanionState = companions.state_of(id_in(args, "npc"))
	return state != null and _is_in(state, id_in(args, "state"))


func apply(rule: StringName, args: Dictionary) -> void:
	var companions: CompanionSystem = CompanionSystem.current(tree())
	if companions == null:
		return
	var npc: StringName = id_in(args, "npc")
	match rule:
		&"companion_join":
			companions.join(npc)
		&"companion_order":
			companions.give_order(npc, id_in(args, "order"))
		&"companion_role":
			companions.give_role(npc, id_in(args, "role"))
		&"companion_heal":
			companions.heal(npc, args["amount"] as float)
		&"muster_companions":
			var spot: StorySpot = StorySpot.find(tree(), id_in(args, "place"))
			if spot != null:
				companions.muster(spot, StringName(args.get("order", "wait") as String))


func _is_in(state: CompanionState, wanted: StringName) -> bool:
	match wanted:
		&"stranded":
			return state.order == CompanionState.STRANDED and not state.is_dead
		&"with_us":
			return state.is_with_us()
		&"safe":
			return state.is_with_us() and state.is_safe
		&"dead":
			return state.is_dead
		&"down":
			return state.is_down()
		&"hurt":
			state.note_body()
			return state.is_with_us() and state.health_share() < 0.8
		&"left":
			var escape: EscapeSystem = EscapeSystem.current(tree())
			var is_saved: bool = escape != null and state.def.npc in escape.survivors()
			return state.is_with_us() and not is_saved
	return state.is_with_us() and state.order == wanted
