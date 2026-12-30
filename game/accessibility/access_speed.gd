class_name AccessSpeed
extends Node
## The player's choice of game speed. The only place that writes Engine.time_scale, so that a hit
## that slows the game and a slower game do not undo each other. A service.

const SETTING: StringName = &"setting.accessibility.game_speed"

## A share that something takes off for a moment, such as the pause when a blow lands.
static var moment: float = 1.0:
	set(value):
		moment = value
		apply()


func _ready() -> void:
	Events.app.flow_changed.connect(_on_flow_changed)
	Events.app.setting_changed.connect(_on_setting_changed)
	# Sandboxes start in the middle of play, without a change of the flow.
	Events.world.world_ready.connect(func(_world: WorldRoot) -> void: apply())
	apply()


## The chosen speed, from 0 to 1. For play that goes on while the flow counts as paused.
static func share() -> float:
	return clampf((Settings.value(SETTING) as String).to_float() / 100.0, 0.25, 1.0)


## Menus, conversations and loading keep their usual speed.
static func apply() -> void:
	var is_playing: bool = GameFlow.state == GameFlow.State.PLAYING
	Engine.time_scale = (share() if is_playing else 1.0) * moment


func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	apply()


func _on_setting_changed(id: StringName, _value: Variant) -> void:
	if id == SETTING:
		apply()
