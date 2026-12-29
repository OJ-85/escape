extends ScenarioTest
## The player walks to a lamp, switches it on, and the save remembers it.


func test_player_switches_a_lamp_and_the_save_keeps_it() -> void:
	await open_sandbox("example_feature")
	var lamp: ExampleBeacon = sandbox.world.find_child("Lamp", true, false) as ExampleBeacon
	assert_false(lamp.lit)
	assert_true(await walk_to(Vector2(60, 0)))
	await press(&"interact")
	assert_true(lamp.lit, "interacting lights the lamp")

	assert_true(Services.save.save_game(&"test"))
	await press(&"interact")
	assert_false(lamp.lit)
	assert_true(Services.save.load_game(&"test"))
	assert_true(lamp.lit, "loading restores the lamp")


func test_lamp_out_of_reach_is_not_switched() -> void:
	await open_sandbox("example_feature")
	await walk_to(Vector2(0, 150))
	await press(&"interact")
	assert_eq(get_tree().get_node_count_in_group(ExampleBeacon.LIT_GROUP), 0)


func test_state_survives_unloading_the_world() -> void:
	await open_sandbox("example_feature")
	var lamp: ExampleBeacon = sandbox.world.find_child("Lamp", true, false) as ExampleBeacon
	lamp.switch()
	var parent: Node = lamp.get_parent()
	parent.remove_child(lamp)
	lamp.free()
	var scene: PackedScene = load("res://game/example_feature/example_beacon.tscn")
	var again: ExampleBeacon = scene.instantiate() as ExampleBeacon
	(again.get_node("Saveable") as Saveable).save_id = &"example_feature.sandbox.lamp"
	parent.add_child(again)
	assert_true(again.lit)
