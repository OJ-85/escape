class_name HideoutCeilingLamp
extends Node
## Makes a lamp that the map placed inside a hideout burn on the generator. Without power the
## house is dark, which is also why the infected like it there.

var _power: HideoutPower = null
var _light: WorldLight = null


## The lamp of a map, if it hangs in this building. Otherwise null.
static func create(lamp: MapLight, area: HideoutArea, power: HideoutPower) -> HideoutCeilingLamp:
	if not area.is_inside(lamp.marker):
		return null
	var wired: HideoutCeilingLamp = HideoutCeilingLamp.new()
	wired._power = power
	wired._light = lamp.get_node("Light") as WorldLight
	return wired


func _ready() -> void:
	_power.changed.connect(_on_changed)
	_on_changed(_power.is_powered())


func _on_changed(powered: bool) -> void:
	_light.enabled = powered
