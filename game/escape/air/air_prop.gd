extends Node2D
## Something at the airfield that only shows a picture and holds a story place.

@export var picture: StringName = &""


func _ready() -> void:
	var sprite: Sprite2D = Assets.sprite(picture)
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)
