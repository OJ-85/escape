extends StoryRule
## Where the player is and what their hideouts are like, as conditions, and the way out of a
## region as an effect. See docs/features/act1.md.


func is_met(rule: StringName, args: Dictionary) -> bool:
	if rule == &"region":
		# The service remembers the region of a run that is over. Only an open one counts, so
		# that no story starts in a sandbox.
		var is_open: bool = RegionPlay.current(tree()) != null
		return is_open and RegionService.current().region_id == id_in(args, "region")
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


## Opens a crossing. While the region behind it is not in the game yet, the run ends with the
## given ending instead, because travelling there would leave a save that cannot be opened.
## Sandboxes have no crossings.
func apply(_rule: StringName, args: Dictionary) -> void:
	var regions: RegionService = RegionService.current()
	if RegionPlay.current(tree()) == null:
		return
	var crossing: StringName = id_in(args, "crossing")
	var here: Dictionary = RegionDef.find(regions.region_id).crossing(crossing)
	if RegionDef.exists(StringName(here["to"] as String)):
		regions.open_crossing(crossing)
	else:
		Events.progress.ending_reached.emit(id_in(args, "ending"))
