extends StoryRule
## Whether any way out has got this far, so that the story does not have to name the routes.

const ORDER: Array[StringName] = [
	EscapeSystem.CHOSEN, EscapeSystem.READY, EscapeSystem.UNDERWAY, EscapeSystem.DONE
]


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var escape: EscapeSystem = EscapeSystem.current(tree())
	if escape == null:
		return false
	var wanted: int = ORDER.find(id_in(args, "state"))
	return escape.on_board().any(
		func(route: RouteDef) -> bool: return ORDER.find(escape.state_of(route.id)) >= wanted
	)
