class_name HideoutStash
extends StaticBody2D
## A `stash` marker of a map: the big chest of a hideout, usable once it is claimed.

var _hideout_id: StringName = &""

@onready var _storage: ItemStorage = $Storage


func map_setup(marker: MapMarker) -> void:
	_hideout_id = HideoutArea.id_for(marker.location)


func _ready() -> void:
	var sprite: Sprite2D = Assets.sprite(&"sprite.world.container_crate")
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)
	($Interactable as Interactable).condition = _is_ours


func save_state() -> Dictionary:
	return _storage.save_state()


func load_state(state: Dictionary) -> void:
	_storage.load_state(state)


func _is_ours(_actor: Node) -> bool:
	return HideoutSystem.current(get_tree()).state_of(_hideout_id).is_claimed
