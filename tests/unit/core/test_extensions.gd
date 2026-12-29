extends GutTest
## Registration files, ordering and replacement.

const FIXTURES: String = "res://tests/unit/core/fixtures/extensions"

var _extensions: Node = null


func before_each() -> void:
	_extensions = autofree((load("res://game/core/extensions/extensions.gd") as GDScript).new())
	_extensions.call(&"load_from", FIXTURES)


func after_each() -> void:
	assert_push_error("nonsense")
	assert_push_error("an id and an existing scene or script")


func _ids(slot: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: ExtensionEntry in _extensions.call(&"entries", slot):
		ids.append(entry.id)
	return ids


func test_entries_are_sorted_by_order_then_id() -> void:
	assert_eq(_ids(&"hud"), [&"first", &"a", &"b"] as Array[StringName])


func test_the_highest_order_replaces_the_default() -> void:
	var entry: ExtensionEntry = _extensions.call(&"pick", &"scenes", &"player")
	assert_eq(entry.params["n"], 2.0)


func test_features_can_declare_slots() -> void:
	assert_eq(_ids(&"shelves"), [&"s"] as Array[StringName])


func test_attach_adds_named_children() -> void:
	var host: Node = Node.new()
	add_child_autofree(host)
	var nodes: Array = _extensions.call(&"attach", &"hud", host)
	assert_eq(nodes.size(), 3)
	assert_eq(host.get_child(0).name, &"First")
