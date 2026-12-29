class_name AirLamp
extends Node2D
## An `air_lamp` marker: a floodlight at the airfield, lit while its generator runs. Plain light,
## not ultraviolet, so it shows the infected and does not stop them.

const COLOUR: Color = Color("#fff0cf")

var _light: WorldLight = WorldLight.new()


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	var tuning: TuningTable = Content.tuning(&"air")
	_light.radius_m = tuning.number("defence.lamp.radius_m")
	_light.brightness = tuning.number("defence.lamp.brightness")
	_light.color = COLOUR
	_light.enabled = false
	add_child(_light)


func _ready() -> void:
	var sprite: Sprite2D = Assets.sprite(&"sprite.world.floodlight")
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)


func _process(_delta: float) -> void:
	var field: AirField = AirField.current(get_tree())
	_light.enabled = field != null and field.has_light()
