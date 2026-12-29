class_name MilitaryFuseBox
extends Node2D
## A `fuse_box` marker: cuts the turrets and searchlights of its location until dawn. Its small
## light shows that there is power.

var location_id: StringName = &""

@onready var _interactable: Interactable = $Interactable
@onready var _pilot: WorldLight = $Pilot


func map_setup(marker: MapMarker) -> void:
	location_id = marker.location.location_id


func _ready() -> void:
	var picture: Sprite2D = Assets.sprite(&"sprite.world.breaker_box")
	picture.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(picture)
	move_child(picture, 0)
	_interactable.hold_seconds = Content.tuning(&"military").number("fuse_box.hold_seconds")
	_interactable.condition = func(_actor: Node) -> bool: return _is_live()
	_interactable.interacted.connect(_on_interacted)


func _process(_delta: float) -> void:
	_pilot.enabled = _is_live()


func _is_live() -> bool:
	var system: MilitarySystem = MilitarySystem.current(get_tree())
	return system != null and system.is_live(location_id)


func _on_interacted(_actor: Node) -> void:
	MilitarySystem.current(get_tree()).cut(location_id)
	Services.audio.play_at(&"sfx.industrial.power_off", global_position, LevelBody.level_of(self))
	NoiseEmitter.of(self).emit_noise(&"noise.military.fuse_box")
	Events.ui.toast_requested.emit(&"military.fuse_box.cut", {})
