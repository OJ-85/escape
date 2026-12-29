class_name AirGenerator
extends Node2D
## An `air_generator` marker: feeds the floodlights of the airfield. The quest mends it, and in
## the night it trips and has to be started again.

const GROUP: StringName = &"air_generator"
const HUM_SECONDS: float = 1.0

var _until_hum: float = 0.0

@onready var restart_spot: Interactable = $Restart/Interactable


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var sprite: Sprite2D = Assets.sprite(&"sprite.world.generator")
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)
	restart_spot.hold_seconds = Content.tuning(&"air").number("defence.restart_seconds")
	restart_spot.condition = _is_tripped
	restart_spot.interacted.connect(_on_restarted)


func _physics_process(delta: float) -> void:
	_until_hum -= delta
	var field: AirField = AirField.current(get_tree())
	if _until_hum > 0.0 or field == null or not field.has_light():
		return
	_until_hum = HUM_SECONDS
	Services.audio.play_at(&"sfx.world.generator", global_position, LevelBody.level_of(self))


func _is_tripped(_actor: Node) -> bool:
	var field: AirField = AirField.current(get_tree())
	return field != null and field.defence != null and not field.defence.has_power


func _on_restarted(_actor: Node) -> void:
	AirField.current(get_tree()).restart_power()
	var level: Layers.Level = LevelBody.level_of(self)
	Services.audio.play_at(&"sfx.hideout.generator_start", global_position, level)
