extends StoryRule
## `place_stands` is true when a location is part of this run. Quests, side stories and jobs that
## need a place which only some runs have ask for it before they are offered.


func is_met(_rule: StringName, args: Dictionary) -> bool:
	return RegionService.current().has_place(id_in(args, "location"))
