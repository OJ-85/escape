class_name WorldRoot
extends Node2D
## Holds everything that exists in the playable world, one container per height level.
## Attaches the `world_systems` extension slot when it enters play.

var _levels: Array[Node2D] = []


## The world currently in play, or null in menus.
static func current(tree: SceneTree) -> WorldRoot:
	return tree.get_first_node_in_group(Groups.WORLD_ROOT) as WorldRoot


func _enter_tree() -> void:
	add_to_group(Groups.WORLD_ROOT)
	if not _levels.is_empty():
		return
	for level: int in Layers.LEVEL_COUNT:
		var container: Node2D = Node2D.new()
		container.name = String(Layers.LEVEL_NAMES[level]).capitalize()
		add_child(container)
		_levels.append(container)


func _ready() -> void:
	Extensions.attach(&"world_systems", self)
	Events.world.world_ready.emit(self)


func level_container(level: Layers.Level) -> Node2D:
	return _levels[level]


## Adds an entity to the world on the given level. Its LevelBody is set before it is ready.
func spawn(entity: Node2D, at: Vector2, level: Layers.Level) -> void:
	entity.position = at
	for body: Node in entity.find_children("*", "LevelBody", true, false):
		(body as LevelBody).level = level
	_levels[level].add_child(entity)


## Moves an entity that is already in the world to another level.
func change_level(entity: Node2D, level: Layers.Level) -> void:
	var body: LevelBody = LevelBody.of(entity)
	if body != null:
		body.level = level
	entity.reparent(_levels[level])
