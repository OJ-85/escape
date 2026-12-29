extends ScenarioTest
## Steps sound like the ground they fall on.


func test_the_ground_decides_the_sound() -> void:
	await open_sandbox("hideout/hideout")
	var tree: SceneTree = get_tree()
	var found: Dictionary[StringName, bool] = {}
	var from: Vector2 = sandbox.player.global_position
	for x: int in range(-24, 25):
		for y: int in range(-16, 17):
			var place: Vector2 = from + Units.PER_METRE * Vector2(x, y)
			found[AudioSurface.at(tree, place, Layers.Level.STREET)] = true
	for surface: StringName in [&"", &"wood"]:
		assert_true(found.has(surface), "some ground is '%s'" % surface)
