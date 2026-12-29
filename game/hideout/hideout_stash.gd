class_name HideoutStash
extends StaticBody2D
## A `stash` marker of a map: the big chest of a hideout, usable once it is claimed.

const GROUP: StringName = &"hideout_stash"
const FUEL: StringName = &"item.fuel"

var hideout_id: StringName = &""

@onready var _storage: ItemStorage = $Storage


func map_setup(marker: MapMarker) -> void:
	hideout_id = HideoutArea.id_for(marker.location)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var sprite: Sprite2D = Assets.sprite(&"sprite.world.container_crate")
	sprite.light_mask = Layers.light_bit(LevelBody.level_of(self))
	add_child(sprite)
	($Interactable as Interactable).condition = _is_ours


## Takes a share of all food, medicine and fuel out, and returns how many things are gone.
func lose_supplies(share: float, random: RandomNumberGenerator) -> int:
	var lost: int = 0
	for index: int in _storage.grid.size():
		var stack: ItemStack = _storage.grid.at(index)
		if stack == null or not _is_supply(stack):
			continue
		# Chance decides about the fraction, so that single things are at risk as well.
		var count: int = floori(stack.count * share + random.randf())
		if count > 0:
			_storage.grid.take(index, count)
			lost += count
	return lost


func save_state() -> Dictionary:
	return _storage.save_state()


func load_state(state: Dictionary) -> void:
	_storage.load_state(state)


static func _is_supply(stack: ItemStack) -> bool:
	var def: ItemDef = ItemDef.of(stack)
	return stack.item_id == FUEL or def.category == &"consumable" and not def.has_tag(&"blueprint")


func _is_ours(_actor: Node) -> bool:
	return HideoutSystem.current(get_tree()).state_of(hideout_id).is_claimed
