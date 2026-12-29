class_name Components
extends RefCounted
## Finds the components of an entity. See docs/contracts/components.md.
##
## An entity is a node in the group `entity`. Its components may sit anywhere below it and
## belong to the nearest entity above them.

const META: StringName = &"_components"


static func entity_of(node: Node) -> Node:
	var current: Node = node
	while current != null:
		if current.is_in_group(Groups.ENTITY):
			return current
		current = current.get_parent()
	return null


## Called by every component in _enter_tree.
static func register(component: Node, key: StringName) -> void:
	var entity: Node = entity_of(component)
	if entity == null:
		push_error("%s needs a parent in the group 'entity'" % component.get_path())
		return
	if not entity.has_meta(META):
		entity.set_meta(META, {})
	(entity.get_meta(META) as Dictionary)[key] = component


## Called by every component in _exit_tree.
static func unregister(component: Node, key: StringName) -> void:
	var entity: Node = entity_of(component)
	if entity != null and find(entity, key) == component:
		(entity.get_meta(META) as Dictionary).erase(key)


static func find(node: Node, key: StringName) -> Node:
	var entity: Node = entity_of(node)
	if entity == null or not entity.has_meta(META):
		return null
	return (entity.get_meta(META) as Dictionary).get(key) as Node
