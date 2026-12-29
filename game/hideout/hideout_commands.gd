extends RefCounted
## Console commands of the hideout feature. They act on the nearest hideout marker.


func _init() -> void:
	Debug.register(
		&"hideout", "hideout [claim|board|fuel <litres>|on|off]", "Show or change it", _hideout
	)
	Debug.register(&"heat", "heat <0-100>", "Set hideout heat", _heat)


func _hideout(words: PackedStringArray) -> String:
	var hideout: Hideout = _nearest()
	if hideout == null:
		return "There is no hideout near"
	var power: HideoutPower = hideout.state.power
	match words[0] if not words.is_empty() else "":
		"claim":
			hideout.state.claim(hideout.area)
		"board":
			for place: HideoutBarricade in _system().barricades(hideout.area.id):
				place.load_state({"built": true, "health": HealthComponent.of(place).max_health})
		"fuel":
			power.add_fuel(words[1].to_float() if words.size() > 1 else power.tank_l())
		"on":
			power.switch(true)
		"off":
			power.switch(false)
	return (
		"%s: claimed %s, heat %.1f, %d W, %.1f l, power %s"
		% [
			hideout.area.id,
			hideout.state.is_claimed,
			hideout.state.heat,
			power.load_w(),
			power.fuel_l,
			power.is_powered()
		]
	)


func _heat(words: PackedStringArray) -> String:
	var hideout: Hideout = _nearest()
	if hideout == null or words.is_empty():
		return "Usage: heat <0-100>, near a hideout"
	hideout.state.set_heat(words[0].to_float())
	return "Heat is %.0f" % hideout.state.heat


func _system() -> HideoutSystem:
	return HideoutSystem.current(Debug.get_tree())


func _nearest() -> Hideout:
	var world: WorldRoot = WorldRoot.current(Debug.get_tree())
	if world == null:
		return null
	var found: Array[Node] = world.find_children("*", "Hideout", true, false)
	return found[0] as Hideout if not found.is_empty() else null
