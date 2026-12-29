extends SavesFixture
## Property test: whatever state an entity is in, saving and loading gives the same state.
## Finds every scene with a Saveable, so new features are covered without a change here.

const ROUNDS: int = 12
const ITEM_COUNT: int = 6
## Scenes that mean nothing until whoever places them has set a property.
const PLACED_WITH: Dictionary[String, Dictionary] = {
	"res://game/items/item_pickup.tscn": {"item_id": &"item.scrap"},
	"res://game/infected/infected.tscn": {"def_id": &"enemy.husk"},
}

var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func before_each() -> void:
	super()
	_random.seed = 20261229


func test_every_saveable_scene_round_trips() -> void:
	var paths: PackedStringArray = _saveable_scenes("res://game")
	assert_gt(paths.size(), 3, "found the scenes")
	assert_has(paths, Extensions.pick(&"scenes", &"player").resource_path)
	for path: String in paths:
		for round_number: int in ROUNDS:
			await _check(path, "%s, round %d" % [path, round_number])


func _check(path: String, label: String) -> void:
	# In this order, because a world stores its state while it is freed.
	new_world()
	saves.reset()
	_spawn(path)
	await wait_physics_frames(1)
	_shuffle_state()
	var before: Dictionary = _states()
	assert_false(before.is_empty(), label)
	assert_true(saves.save_game(&"slot_1"), label)
	world.free()
	saves.reset()
	assert_true(saves.load_game(&"slot_1"), label)
	new_world()
	_spawn(path)
	assert_eq_deep(_states(), before)


func _spawn(path: String) -> void:
	var entity: Node2D = (load(path) as PackedScene).instantiate() as Node2D
	var properties: Dictionary = PLACED_WITH.get(path, {})
	for property: String in properties:
		entity.set(property, properties[property])
	var number: int = 0
	for node: Node in entity.find_children("*", "Saveable", true, false):
		number += 1
		if (node as Saveable).save_id == &"":
			(node as Saveable).save_id = StringName("test.saveable_%d" % number)
	world.spawn(entity, Vector2(64, 32), Layers.Level.STREET)


## Through JSON, because that is what a save keeps.
func _states() -> Dictionary:
	var result: Dictionary = {}
	for node: Node in get_tree().get_nodes_in_group(Groups.SAVEABLE):
		result[String((node as Saveable).save_id)] = (node as Saveable).capture()
	return JSON.parse_string(JSON.stringify(result))


func _shuffle_state() -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.SAVEABLE):
		var record: Dictionary = JSON.parse_string(JSON.stringify((node as Saveable).capture()))
		record["state"] = _shuffled(record["state"])
		(node as Saveable).apply(record)
		_fill(InventoryComponent.of(node))


func _fill(inventory: InventoryComponent) -> void:
	if inventory == null:
		return
	var items: Array[ContentDef] = Content.items.all()
	for _index: int in ITEM_COUNT:
		var item: ContentDef = items[_random.randi_range(0, items.size() - 1)]
		var state: Dictionary = {"durability": snappedf(_random.randf(), 0.01)}
		inventory.give(ItemStack.create(item.id, 1, state))


## Smaller numbers and other switches are valid wherever the original was.
func _shuffled(value: Variant) -> Variant:
	if value is bool:
		return _random.randf() < 0.5
	if value is float:
		var number: float = value
		var smaller: float = number * _random.randf()
		return roundf(smaller) if number == roundf(number) else smaller
	if value is Dictionary:
		var dictionary: Dictionary = {}
		for key: String in value:
			dictionary[key] = _shuffled(value[key])
		return dictionary
	if value is Array:
		return (value as Array).map(_shuffled)
	return value


func _saveable_scenes(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for child: String in DirAccess.get_directories_at(folder):
		if child != "sandbox":
			result.append_array(_saveable_scenes(folder.path_join(child)))
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() != "tscn":
			continue
		var path: String = folder.path_join(file)
		var root: Node = (load(path) as PackedScene).instantiate()
		var is_entity: bool = root is Node2D and root.is_in_group(Groups.ENTITY)
		if is_entity and not root.find_children("*", "Saveable", true, false).is_empty():
			result.append(path)
		root.free()
	return result
