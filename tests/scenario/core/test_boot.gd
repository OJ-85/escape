extends GutTest
## The main scene must start from a clean state, open the menu, and from there put a world
## with a player in play.


func test_main_scene_boots_into_the_menu_and_a_world() -> void:
	var tree: SceneTree = get_tree()
	var test_scene: Node = tree.current_scene
	GameFlow.force(GameFlow.State.BOOT)
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	add_child((load(path) as PackedScene).instantiate())
	await wait_physics_frames(30)
	assert_eq(GameFlow.state, GameFlow.State.MENU)
	var saves: SaveFiles = Services.save as SaveFiles
	await (Services.other(&"flow") as FlowService).new_game(FlowService.SMOKE_SLOT)
	var opened: Node = tree.current_scene
	assert_not_null(WorldRoot.current(tree))
	assert_eq(tree.get_node_count_in_group(Groups.PLAYER), 1)
	tree.current_scene = test_scene
	opened.free()
	saves.delete_run(FlowService.SMOKE_SLOT)
	saves.reset()
	tree.auto_accept_quit = true
	GameFlow.force(GameFlow.State.BOOT)
