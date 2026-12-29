extends ScenarioTest


func test_rigs_walk_act_and_bleed() -> void:
	await open_sandbox("art/rigs")
	var walkers: Array[Node] = sandbox.world.find_children("*", "ArtWalker", true, false)
	assert_eq(walkers.size(), 7)
	var walker: ArtWalker = sandbox.world.find_child("PlayerRun", true, false) as ArtWalker
	await seconds(0.5)
	assert_almost_eq(Units.to_metres(walker.rig.velocity.length()), walker.speed_mps, 0.3)
	assert_string_contains(Debug.execute("effect fx.combat.hit"), "fx.combat.hit")
	var effects: Node = sandbox.world.find_children("*", "ArtEffects", true, false)[0]
	assert_eq((effects as ArtEffects).decal_count(), 1)
	await seconds(3.0)
	assert_eq(walker.rig.get_child_count(), 3, "a rig does not gather nodes")
