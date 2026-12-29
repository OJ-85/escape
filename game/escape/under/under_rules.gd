extends StoryRule
## The conditions `under_step`, for how far the player got below the Line, and `route_packed`,
## for whether everything of one requirement is in the bag of a route.


func is_met(rule: StringName, args: Dictionary) -> bool:
	if rule == &"route_packed":
		return _is_packed(args)
	var system: UnderSystem = UnderSystem.current(tree())
	return system != null and system.has_done(id_in(args, "step"))


func _is_packed(args: Dictionary) -> bool:
	var escape: EscapeSystem = EscapeSystem.current(tree())
	var route: RouteDef = RouteDef.find(id_in(args, "route"))
	if escape == null or route == null:
		return false
	var need: RouteRequirement = route.need(id_in(args, "need"))
	return need != null and escape.is_met(route.id, need)
