class_name Saveable
extends Node
## Makes its parent part of the save. See docs/contracts/saves.md.
##
## The parent implements `save_state() -> Dictionary` and `load_state(state: Dictionary)`.
## State is kept while the parent is unloaded, so streamed chunks need no extra work.

## Unique and stable, such as &"millrace.school.locker_3". Never derived from a node path.
@export var save_id: StringName = &""
## Set this for entities created during play, so loading can create them again.
@export_file("*.tscn") var respawn_scene: String = ""


## A new ID for an entity created during play.
static func make_id(prefix: String) -> StringName:
	return StringName("%s.%08x%08x" % [prefix, randi(), randi()])


func _enter_tree() -> void:
	add_to_group(Groups.SAVEABLE)


## The parent must be complete before state is applied, and children are ready before parents.
func _ready() -> void:
	if save_id == &"":
		push_error("%s has no save_id" % get_path())
		return
	var target: Node = get_parent()
	if target.is_node_ready():
		_restore()
	else:
		target.ready.connect(_restore, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	if save_id != &"" and not Services.save.is_destroyed(save_id):
		Services.save.store_state(save_id, capture())


func capture() -> Dictionary:
	var record: Dictionary = {"state": get_parent().call(&"save_state")}
	var entity: Node2D = get_parent() as Node2D
	if respawn_scene != "" and entity != null:
		record["scene"] = respawn_scene
		record["position"] = [entity.position.x, entity.position.y]
		record["level"] = LevelBody.level_of(self)
	return record


func apply(record: Dictionary) -> void:
	get_parent().call(&"load_state", record["state"])


## Call before removing the parent for good, such as when an item is picked up.
func mark_destroyed() -> void:
	Services.save.mark_destroyed(save_id)


func _restore() -> void:
	if Services.save.is_destroyed(save_id):
		get_parent().queue_free()
	elif Services.save.has_state(save_id):
		apply(Services.save.get_state(save_id))
