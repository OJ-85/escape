class_name HideoutState
extends RefCounted
## What is remembered about one hideout, wherever the player is. HideoutSystem owns it.

const HEAT_MAX: float = 100.0

var id: StringName = &""
var is_claimed: bool = false
## From 0 to 100. Decides how large the next siege is.
var heat: float = 0.0
var power: HideoutPower = HideoutPower.new()
## Where the building stands, known once it is claimed.
var bounds: Rect2 = Rect2()
var level: Layers.Level = Layers.Level.STREET


func _init(hideout_id: StringName) -> void:
	id = hideout_id
	power.changed.connect(_on_power_changed)


## Heat from one noise. Quiet ones do not count, and it grows with the square of the rest, so
## a gunshot matters far more than a sprint.
static func heat_of_noise(radius_m: float) -> float:
	var tuning: TuningTable = Content.tuning(&"hideout")
	var over: float = maxf(radius_m - tuning.number("heat.quiet_noise_m"), 0.0)
	return tuning.number("heat.noise_factor") * (over / 10.0) ** 2


func claim(area: HideoutArea) -> void:
	locate(area)
	is_claimed = true
	Events.hideout.claimed.emit(id)
	set_heat(Content.tuning(&"hideout").number("heat.at_claim"))


func locate(area: HideoutArea) -> void:
	bounds = area.world_rect()
	level = area.level


## Whether a place is in the building or within a distance around it.
func covers(point: Vector2, on_level: Layers.Level, margin_m: float = 0.0) -> bool:
	return is_claimed and on_level == level and bounds.grow(Units.m(margin_m)).has_point(point)


## Announced only when the whole number changes, because it rises in tiny steps.
func set_heat(value: float) -> void:
	var before: int = floori(heat)
	heat = clampf(value, 0.0, HEAT_MAX)
	if floori(heat) != before:
		Events.hideout.heat_changed.emit(id, heat)


func save_state() -> Dictionary:
	return {
		"claimed": is_claimed,
		"heat": heat,
		"bounds": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y],
		"level": level,
		"power": power.save_state(),
	}


func load_state(state: Dictionary) -> void:
	is_claimed = state["claimed"] as bool
	var box: Array = state["bounds"]
	bounds = Rect2(box[0] as float, box[1] as float, box[2] as float, box[3] as float)
	level = int(state["level"] as float) as Layers.Level
	power.load_state(state["power"] as Dictionary)
	set_heat(state["heat"] as float)


func _on_power_changed(powered: bool) -> void:
	Events.hideout.power_changed.emit(id, powered)
