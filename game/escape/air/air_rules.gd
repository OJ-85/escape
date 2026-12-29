extends StoryRule
## The condition `air_night`, how far the last step of the Air route has got, and the effect
## `air_rest`, which sleeps until dusk.

const DUSK: StringName = &"phase_start.dusk"


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var field: AirField = AirField.current(tree())
	if field == null:
		return false
	return field.is_held if id_in(args, "state") == &"held" else field.is_flown


func apply(_rule: StringName, _args: Dictionary) -> void:
	GameClock.advance_to_hour(Content.tuning(&"clock").number(DUSK))
