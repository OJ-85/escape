extends StoryRule
## How the conversation at the door speaks with the event it belongs to.


func is_met(_rule: StringName, args: Dictionary) -> bool:
	var guest: NightGuest = NightGuest.current(tree())
	return guest != null and guest.def.id == id_in(args, "event")


func apply(rule: StringName, _args: Dictionary) -> void:
	var guest: NightGuest = NightGuest.current(tree())
	if guest == null:
		return
	if rule == &"night_guest_draws":
		guest.draw_enemies()
	else:
		guest.send_away()
