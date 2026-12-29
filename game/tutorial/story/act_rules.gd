extends StoryRule
## Where the player is and what their hideouts are like, as conditions.
## See docs/features/act1.md.


func is_met(rule: StringName, args: Dictionary) -> bool:
	if rule == &"region":
		return RegionService.current().region_id == id_in(args, "region")
	var hideouts: HideoutSystem = HideoutSystem.current(tree())
	if hideouts == null:
		return false
	var id: StringName = id_in(args, "hideout")
	var state: HideoutState = hideouts.state_of(id)
	match rule:
		&"hideout_claimed":
			return state.is_claimed
		&"hideout_powered":
			return state.is_claimed and state.power.is_powered()
		&"hideout_boarded":
			return hideouts.barricades(id).any(
				func(place: HideoutBarricade) -> bool: return place.is_built
			)
	return false
