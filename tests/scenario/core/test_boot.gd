extends GutTest
## The main scene must start from a clean state and put a world with a player in play.


func test_main_scene_boots_into_a_world() -> void:
	var tree: SceneTree = get_tree()
	var test_scene: Node = tree.current_scene
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	add_child((load(path) as PackedScene).instantiate())
	await wait_physics_frames(30)
	var opened: Node = tree.current_scene
	assert_not_null(WorldRoot.current(tree))
	assert_eq(tree.get_node_count_in_group(Groups.PLAYER), 1)
	tree.current_scene = test_scene
	opened.free()
