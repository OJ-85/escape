class_name LevelBody
extends Node
## Which height level an entity is on. Sets the root body's collision and drawing order.

signal level_changed(from: Layers.Level, to: Layers.Level)

const KEY: StringName = &"level"

@export var level: Layers.Level = Layers.Level.STREET:
	set = _set_level
## The physics category of the entity's root, if the root is a physics body or area.
@export var category: Layers.Category = Layers.Category.NPC
@export var collides_with: Array[Layers.Category] = [
	Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP
]


static func of(node: Node) -> LevelBody:
	return Components.find(node, KEY) as LevelBody


## The level of any node inside an entity. Things without a LevelBody are on the street.
static func level_of(node: Node) -> Layers.Level:
	var body: LevelBody = of(node)
	return body.level if body != null else Layers.Level.STREET


## Calls `apply(level)` now and again on every change. Used by the other components.
static func follow(node: Node, apply: Callable) -> void:
	var body: LevelBody = of(node)
	if body == null:
		apply.call(Layers.Level.STREET)
		return
	apply.call(body.level)
	# A weapon or panel may be freed before its entity, so check before calling back.
	body.level_changed.connect(
		func(_from: Layers.Level, to: Layers.Level) -> void:
			if apply.is_valid():
				apply.call(to)
	)


func _enter_tree() -> void:
	Components.register(self, KEY)
	_apply()


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _set_level(value: Layers.Level) -> void:
	var previous: Layers.Level = level
	level = value
	if previous == value or not is_inside_tree():
		return
	_apply()
	level_changed.emit(previous, value)
	Events.world.entity_level_changed.emit(Components.entity_of(self), previous, value)


func _apply() -> void:
	var entity: Node = Components.entity_of(self)
	if entity is CanvasItem:
		(entity as CanvasItem).z_index = Layers.z_for(level)
		(entity as CanvasItem).z_as_relative = false
	if entity is CollisionObject2D:
		(entity as CollisionObject2D).collision_layer = Layers.bit(category, level)
		(entity as CollisionObject2D).collision_mask = Layers.mask(collides_with, level)
