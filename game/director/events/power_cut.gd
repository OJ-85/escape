extends NightEvent
## The street lights flicker and go out for a while. Hideouts hear of it through
## `DirectorEvents.power_cut` and stop their generator themselves.

var _lights: Array[WorldLight] = []
var _seconds: float = 0.0


func begin() -> bool:
	var centre: Vector2 = director.player().global_position
	var radius: float = def.param("radius_m")
	for node: Node in director.get_tree().get_nodes_in_group(Groups.LIGHT_SOURCE):
		var light: WorldLight = node as WorldLight
		# Only lamps that belong to the map. Torches and fires need no power line.
		if light == null or not light.get_parent() is MapLight or not light.enabled:
			continue
		if (light.get_parent() as MapLight).on_generator:
			continue
		if light.global_position.distance_to(centre) <= Units.m(radius):
			_lights.append(light)
	NightDirector.events().power_cut.emit(centre, radius, def.param("seconds"))
	return true


func tick(delta: float) -> void:
	_seconds += delta
	var flickers: bool = _seconds < def.param("flicker_seconds") and not AccessFlash.is_calm()
	for light: WorldLight in _living_lights():
		(light.get_parent() as MapLight).has_power = flickers and fmod(_seconds, 0.3) < 0.15
	if _seconds >= def.param("seconds"):
		end()


func finish() -> void:
	for light: WorldLight in _living_lights():
		(light.get_parent() as MapLight).has_power = true


## Lights vanish with their chunk, and come back lit.
func _living_lights() -> Array[WorldLight]:
	var result: Array[WorldLight] = []
	for index: int in range(_lights.size() - 1, -1, -1):
		if is_instance_valid(_lights[index]):
			result.append(_lights[index])
		else:
			_lights.remove_at(index)
	return result
