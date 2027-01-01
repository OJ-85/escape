class_name MapThing
extends StaticBody2D
## Base of the things a blueprint places. MapChunk sets the level and save ID, then calls
## map_setup, before the thing enters the tree.

var marker: MapMarker = null

@onready var visual: Node2D = $Visual
@onready var interactable: Interactable = $Interactable


func map_setup(from: MapMarker) -> void:
	marker = from


func _ready() -> void:
	visual.light_mask = Layers.light_bit(LevelBody.level_of(self))
	interactable.interacted.connect(_on_interacted)
	LevelBody.follow(self, _apply_level)
	_refresh()


func tuning() -> TuningTable:
	return Content.tuning(&"world")


func world_events() -> WorldMapEvents:
	return Events.domain(&"world_map") as WorldMapEvents


## Shows a sprite in place of the current one. Pass &"" to show nothing.
func show_sprite(id: StringName) -> void:
	for old: Node in visual.get_children():
		old.free()
	if id == &"":
		return
	var sprite: Sprite2D = Assets.sprite(id)
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	visual.add_child(sprite)


## Brings the nodes in line with the state. Called at the start and after every change.
func _refresh() -> void:
	pass


func _on_interacted(_actor: Node) -> void:
	pass


func _apply_level(_level: Layers.Level) -> void:
	pass
