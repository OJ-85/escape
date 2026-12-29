class_name DenThing
extends Node2D
## Base of the things a den map places: shows one picture on its height level.

var _sprite: Sprite2D = null


func show_sprite(id: StringName) -> void:
	if _sprite != null:
		_sprite.queue_free()
	_sprite = Assets.sprite(id)
	_sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(_sprite)
	move_child(_sprite, 0)


func den() -> DenSystem:
	return DenSystem.current(get_tree())


## Under the feet of everybody on the level.
func lie_flat() -> void:
	z_index = Layers.z_for(LevelBody.level_of(self)) - 12
