extends GutTest
## The main scene must start from a clean state without errors.


func test_main_scene_boots() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene: PackedScene = load(path) as PackedScene
	assert_not_null(scene)
	var boot: Node = scene.instantiate()
	add_child_autofree(boot)
	await wait_physics_frames(30)
	assert_true(boot.is_inside_tree())
