class_name QuestObjective
extends RefCounted
## One running objective. A type is a script that extends this, registered in the
## `quest_objectives` slot under the name used as `type` in quest files.

## The count is new. QuestLog listens.
signal progressed(objective: QuestObjective)

var quest_id: StringName = &""
var id: StringName = &""
## The objective as written in the quest file.
var data: Dictionary = {}
var needed: int = 1
var count: int = 0


## Starts listening to events. Called when the stage starts and after loading a save.
func begin() -> void:
	pass


## Lets go of everything that `begin` connected.
func end() -> void:
	pass


## Called several times a second, for types that look at the world instead of at events.
func refresh() -> void:
	pass


func set_count(value: int) -> void:
	var limited: int = clampi(value, 0, needed)
	if limited != count:
		count = limited
		progressed.emit(self)


func add(amount: int = 1) -> void:
	set_count(count + amount)


## Whether this objective is waiting for a place to be used.
func wants_place(_place_id: StringName) -> bool:
	return false


func text(key: String) -> StringName:
	return StringName(data.get(key, "") as String)


static func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func player() -> Node2D:
	return tree().get_first_node_in_group(Groups.PLAYER) as Node2D


static func inventory() -> InventoryComponent:
	var owner: Node2D = player()
	return InventoryComponent.of(owner) if owner != null else null
