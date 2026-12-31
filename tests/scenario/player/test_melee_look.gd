extends ScenarioTest


func test_the_trail_follows_the_hand_and_expires_before_the_next_blow() -> void:
	await open_sandbox("player")
	var rig := sandbox.player.get_node("Visual") as ArtRig
	var trail := rig.get_node("SwingTrail") as Line2D
	InventoryComponent.of(sandbox.player).pick_up(ItemStack.create(&"item.fire_axe", 1))
	assert_eq(rig._action, &"draw")
	await seconds(.35)
	assert_eq(rig._stance, &"guard")
	assert_true(MeleeAttacker.of(sandbox.player).attack_light())
	assert_eq(rig._action, &"backhand")
	for frame: int in 6:
		rig.advance(.016)
		await get_tree().process_frame
	assert_gt(trail.get_point_count(), 1)
	await seconds(.42)
	assert_eq(trail.get_point_count(), 0)


func test_missing_a_heavy_swing_uses_the_extra_recovery() -> void:
	await open_sandbox("player")
	var rig := sandbox.player.get_node("Visual") as ArtRig
	var attacker := MeleeAttacker.of(sandbox.player)
	InventoryComponent.of(sandbox.player).pick_up(ItemStack.create(&"item.fire_axe", 1))
	assert_true(attacker.begin_heavy())
	attacker.release_heavy()
	await seconds(.72)
	assert_eq(attacker.state, MeleeAttacker.State.RECOVERY)
	assert_eq(rig._action, &"miss_recover")
	await seconds(1.5)
	assert_eq(rig._action, &"")
