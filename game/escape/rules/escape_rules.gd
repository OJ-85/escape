extends StoryRule
## The conditions `route` and `cauterize`, and the effects around the deadline and survivors.


func is_met(rule: StringName, args: Dictionary) -> bool:
	var escape: EscapeSystem = EscapeSystem.current(tree())
	if escape == null:
		return false
	if rule == &"route":
		return escape.state_of(id_in(args, "route")) == id_in(args, "state")
	var clock: CauterizeClock = escape.clock
	if args.has("known") and (args["known"] as bool) != clock.is_known:
		return false
	if args.has("fate") and id_in(args, "fate") != clock.fate():
		return false
	if not args.has("min") and not args.has("max"):
		return true
	return clock.is_running() and is_between(clock.days_left(), args)


func apply(rule: StringName, args: Dictionary) -> void:
	var escape: EscapeSystem = EscapeSystem.current(tree())
	if escape == null:
		return
	match rule:
		&"learn_cauterize":
			escape.learn_cauterize()
		&"delay_cauterize":
			escape.delay_cauterize(id_in(args, "action"), int(args["days"] as float))
		&"stop_cauterize":
			escape.stop_cauterize()
		&"save_survivor":
			escape.set_survivor(id_in(args, "npc"), args.get("saved", true) as bool)
