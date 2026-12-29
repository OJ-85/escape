class_name HideoutLamp
extends HideoutFitting
## An ultraviolet lamp. While the generator feeds it, its light burns the infected and drives
## them back: HideoutSystem does that for every ultraviolet light.

var is_on: bool = false

@onready var _light: WorldLight = $Light
@onready var _switch: Interactable = $Switch


func _ready() -> void:
	super()
	var tuning: TuningTable = Content.tuning(&"hideout")
	_light.radius_m = tuning.number("lamp.radius_m")
	_light.brightness = tuning.number("lamp.brightness")
	_light.uv = 1.0
	_light.refresh()
	_interactable.hold_seconds = tuning.number("place.take_down_seconds")
	_switch.interacted.connect(func(_actor: Node) -> void: switch(not is_on))
	_process(0.0)


func _process(_delta: float) -> void:
	_light.enabled = is_on and home().power.feeds(load_id())
	_switch.prompt_key = &"hideout.lamp.off" if is_on else &"hideout.lamp.on"


## Returns false when the generator cannot carry one more.
func switch(on: bool) -> bool:
	if on and not home().power.connect_load(load_id(), def.load_w):
		Events.ui.toast_requested.emit(&"hideout.power.overload", {})
		return false
	if not on:
		home().power.disconnect_load(load_id())
	is_on = on
	return true


func save_state() -> Dictionary:
	var state: Dictionary = super()
	state["on"] = is_on
	return state


func load_state(state: Dictionary) -> void:
	super(state)
	is_on = state["on"] as bool
