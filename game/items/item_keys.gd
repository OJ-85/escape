extends Node
## Opens locked doors for whoever carries what fits: the door's key, which is kept, or a
## lockpick for a simple lock, which breaks.

const LOCKPICK: StringName = &"item.lockpick"
const SIMPLE: String = "simple"


func _ready() -> void:
	(Events.domain(&"world_map") as WorldMapEvents).unlock_requested.connect(_on_unlock_requested)


func _on_unlock_requested(door: Node, actor: Node) -> void:
	var thing: MapDoor = door as MapDoor
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	if thing == null or thing.marker == null or inventory == null:
		return
	var key: StringName = StringName(thing.marker.text("key"))
	if key != &"" and inventory.count_of(key) > 0:
		_unlock(thing, &"items.key_used", key)
	elif thing.marker.text("lock") == SIMPLE and inventory.spend(LOCKPICK, 1):
		_unlock(thing, &"items.lock_picked", LOCKPICK)


func _unlock(door: MapDoor, message: StringName, item: StringName) -> void:
	door.unlock()
	var def: ItemDef = Content.items.get_def(item) as ItemDef
	Events.ui.toast_requested.emit(message, {"item": Localization.text(def.name_key)})
