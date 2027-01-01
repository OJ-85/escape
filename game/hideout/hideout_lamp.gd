class_name HideoutLamp
extends HideoutFitting
## An ultraviolet lamp. While the generator feeds it, its light burns the infected and drives
## them back: HideoutSystem does that for every ultraviolet light.

const MATERIAL_ITEM: StringName = &"item.scrap"

var is_on: bool = false
## Gives no light until somebody mends it.
var is_broken: bool = false

@onready var _tube := HideoutIndicators.new(HideoutIndicators.Kind.TUBE)

@onready var _light: WorldLight = $Light
@onready var _switch: Interactable = $Switch


func _ready() -> void:
	super()
	add_child(_tube)
	var tuning: TuningTable = Content.tuning(&"hideout")
	_light.radius_m = tuning.number("lamp.radius_m")
	_light.brightness = tuning.number("lamp.brightness")
	_light.uv = 1.0
	_light.refresh()
	_interactable.hold_seconds = tuning.number("place.take_down_seconds")
	_switch.interacted.connect(_on_switch)
	_process(0.0)


func _process(delta: float) -> void:
	_light.enabled = is_on and home().power.feeds(load_id())
	_tube.feed(delta, _light.enabled)
	_switch.prompt_key = &"hideout.lamp.off" if is_on else &"hideout.lamp.on"
	if is_broken:
		_switch.prompt_key = &"hideout.lamp.mend"


## Returns false when the generator cannot carry one more.
func switch(on: bool) -> bool:
	if on and is_broken:
		return false
	if on and not home().power.connect_load(load_id(), def.load_w):
		Events.ui.toast_requested.emit(&"hideout.power.overload", {})
		return false
	if not on:
		home().power.disconnect_load(load_id())
	is_on = on
	return true


func can_be_wrecked() -> bool:
	return not is_broken


func wreck() -> void:
	switch(false)
	is_broken = true


## Needs some scrap.
func mend(actor: Node) -> bool:
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	var count: int = Content.tuning(&"hideout").integer("lamp.mend_scrap")
	if inventory == null or not inventory.spend(MATERIAL_ITEM, count):
		var item: ItemDef = Content.items.get_def(MATERIAL_ITEM) as ItemDef
		var needs: Dictionary = {"count": count, "item": Localization.text(item.name_key)}
		Events.ui.toast_requested.emit(&"hideout.trap.needs", needs)
		return false
	is_broken = false
	return true


## Or taking it down and setting it up again would be a free repair.
func take_down(actor: Node) -> void:
	if not is_broken or mend(actor):
		super(actor)


func save_state() -> Dictionary:
	var state: Dictionary = super()
	state["on"] = is_on
	state["broken"] = is_broken
	return state


func load_state(state: Dictionary) -> void:
	super(state)
	is_on = state["on"] as bool
	# Saves from before lamps could break do not say.
	is_broken = state.get("broken", false) as bool


func _on_switch(actor: Node) -> void:
	if is_broken:
		mend(actor)
	else:
		switch(not is_on)
