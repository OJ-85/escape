class_name ItemContainer
extends StaticBody2D
## A plain container for sandboxes and simple props. Other entities can hold items too, by
## adding an ItemStorage.

@export var sprite: StringName = &"sprite.items.crate"


func _ready() -> void:
	add_child(Assets.sprite(sprite))


func save_state() -> Dictionary:
	return ItemStorage.of(self).save_state()


func load_state(state: Dictionary) -> void:
	ItemStorage.of(self).load_state(state)
