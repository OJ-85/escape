extends StealthScenario


func _pose() -> StealthTakedown.Contact:
	return StealthTakedown.of(sandbox.player)._pair


func test_interrupt_a_grab_without_moving_either_actor() -> void:
	await open_sandbox("stealth/range")
	hold_still()
	Input.action_press(&"crouch")
	sandbox.player.position = at_m(-1, 0)
	sandbox.player.rotation = 0.
	var victim := await add(&"enemy.husk", Vector2.ZERO, 30)
	await seconds(.1)
	var before := victim.position
	await press(&"interact")
	await seconds(.32)
	assert_eq(_pose().first, &"takedown_blunt")
	assert_eq(_pose().second, &"taken_behind")
	assert_eq(victim.position, before)
	var hand := (sandbox.player.get_node("Visual") as ArtRig).socket(&"hand_l")
	var torso := (victim as Infected).rig().socket(&"torso")
	assert_lt(hand.global_position.distance_to(torso.global_position), .01)
	HealthComponent.of(sandbox.player).apply_damage(DamageInfo.create(5., DamageInfo.BLUNT))
	assert_eq(_pose().first, &"")
	assert_eq(_pose().second, &"")
	assert_false(HealthComponent.of(victim).is_dead())


func test_cancel_help_keeps_the_companion_down() -> void:
	await open_sandbox("companions")
	Debug.execute("companion companions.teo down")
	await seconds(.3)
	var system := CompanionSystem.current(get_tree())
	var friend := system.find(CompanionWitness.TEO)
	assert_true(await bot.go_to(friend.global_position, 30., 10.))
	Input.action_press(&"interact")
	await seconds(.88)
	assert_eq(_pose().first, &"rescue")
	assert_eq(_pose().second, &"rise")
	Input.action_release(&"interact")
	await seconds(.12)
	assert_eq(_pose().first, &"")
	assert_true(system.state_of(CompanionWitness.TEO).is_down())
	await bot.hold(&"interact", 2.5)
	assert_false(system.state_of(CompanionWitness.TEO).is_down())
	assert_eq(_pose().second, &"")


func test_the_drop_preview_lets_go_if_the_target_moves_before_landing() -> void:
	await open_sandbox("traversal/roof_course")
	hold_still()
	GameClock.set_time(1, 23.5)
	var player := sandbox.player as PlayerController
	player.place(at_m(48.5, 5.9), Layers.Level.ROOF)
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	await seconds(.1)
	Input.action_press(&"crouch")
	bot.steer(Vector2.RIGHT)
	await seconds(.1)
	var move := TraversalComponent.of(player).plan()
	assert_eq(move.kind, TraversalMove.DROP)
	bot.steer(Vector2.ZERO)
	player.rotation = 0.
	var victim := InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", move.to, Layers.Level.STREET
	)
	await wait_physics_frames(2)
	await press(&"traverse")
	assert_true(await bot.wait_until(func() -> bool: return _pose().second == &"taken_drop", .25))
	victim.global_position += Vector2.DOWN * Units.m(3.)
	await seconds(.12)
	assert_eq(_pose().second, &"")
	assert_true(
		await bot.wait_until(
			func() -> bool: return LevelBody.level_of(player) == Layers.Level.STREET, 3.
		)
	)
	assert_false(HealthComponent.of(victim).is_dead())


func test_sleeper_is_selected_before_the_stagger_wakes_it() -> void:
	await open_sandbox("stealth/range")
	hold_still()
	sandbox.player.position = at_m(-1, 0)
	sandbox.player.rotation = 0.
	Input.action_press(&"crouch")
	var victim := InfectedSystem.current(get_tree()).spawn(
		&"enemy.husk", Vector2.ZERO, Layers.Level.STREET, &"", true
	)
	await wait_physics_frames(3)
	assert_eq(victim.state, Infected.State.DORMANT)
	await press(&"interact")
	await seconds(.2)
	assert_eq(_pose().first, &"takedown_sleeper")
	assert_eq(_pose().second, &"taken_sleeper")
	await seconds(.8)
	assert_true(HealthComponent.of(victim).is_dead())
