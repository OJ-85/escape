extends ScenarioTest
## The player fights training dummies through the input actions.


func _dummy(dummy_name: String) -> CombatTrainingDummy:
	return sandbox.world.find_child(dummy_name, true, false) as CombatTrainingDummy


## Turns the player whichever way its scene aims: with the stick, or by its rotation.
func _face(direction: Vector2) -> void:
	_steer(&"aim_right", &"aim_left", direction.x)
	_steer(&"aim_down", &"aim_up", direction.y)
	sandbox.player.rotation = direction.angle()
	await seconds(0.3)


func _swing() -> void:
	await press(&"attack_light")
	await seconds(1.0)


func test_three_light_hits_kill_the_reference_target() -> void:
	await open_sandbox("combat/training")
	var dummy: CombatTrainingDummy = _dummy("Dummy")
	var health: HealthComponent = HealthComponent.of(dummy)
	assert_true(await walk_to(Vector2(40, 0)))
	await _face(Vector2.RIGHT)
	watch_signals(health)
	for hits: int in [1, 2, 3]:
		assert_false(health.is_dead(), "alive before hit %d" % hits)
		sandbox.player.global_position = dummy.global_position - Vector2(36, 0)
		await _swing()
		assert_signal_emit_count(health, "damaged", hits)
	assert_true(health.is_dead())
	assert_eq(Engine.time_scale, 1.0)
	await seconds(1.5)
	assert_false(health.is_dead(), "the dummy stands up again")


func test_attacks_do_not_reach_the_roof() -> void:
	await open_sandbox("combat/training")
	var roof: HealthComponent = HealthComponent.of(_dummy("Upstairs"))
	assert_true(await walk_to(Vector2(-50, 0)))
	await _face(Vector2.LEFT)
	await _swing()
	assert_eq(roof.health, roof.max_health)
	sandbox.world.change_level(sandbox.player, Layers.Level.ROOF)
	await _swing()
	assert_lt(roof.health, roof.max_health, "the same swing lands from the roof")


func test_attacks_do_not_pass_a_wall() -> void:
	await open_sandbox("combat/training")
	var hidden: HealthComponent = HealthComponent.of(_dummy("Hidden"))
	sandbox.player.global_position = Vector2(-42, 120)
	await _face(Vector2.LEFT)
	await _swing()
	assert_eq(hidden.health, hidden.max_health)


func test_low_swings_cripple_the_legs() -> void:
	await open_sandbox("combat/training")
	var dummy: CombatTrainingDummy = _dummy("Dummy")
	assert_true(await walk_to(Vector2(40, 0)))
	await _face(Vector2.RIGHT)
	Input.action_press(&"crouch")
	for hits: int in 2:
		sandbox.player.global_position = dummy.global_position - Vector2(36, 0)
		await _swing()
	assert_true(CombatBody.of(dummy).is_broken(CombatDamage.LEGS))
	assert_false(HealthComponent.of(dummy).is_dead())


func test_blocking_a_fighter_saves_health() -> void:
	await open_sandbox("combat/training")
	var fighter: CombatTrainingDummy = _dummy("Fighter")
	var health: HealthComponent = HealthComponent.of(sandbox.player)
	sandbox.player.global_position = fighter.global_position + Vector2(0, 28)
	await _face(Vector2.UP)
	await seconds(1.5)
	var open_loss: float = health.max_health - health.health
	assert_gt(open_loss, 0.0, "the fighter hits an open player")
	health.revive(health.max_health)
	sandbox.player.global_position = fighter.global_position + Vector2(0, 28)
	Input.action_press(&"block")
	await seconds(1.5)
	assert_lt(health.max_health - health.health, open_loss * 0.5)
	assert_lt(health.health, health.max_health, "the blocked hit did land")


func test_player_wounds_are_saved() -> void:
	await open_sandbox("combat/training")
	var wounds: CombatWounds = CombatWounds.of(sandbox.player)
	assert_eq(Debug.execute("wound fracture"), "Now fracture")
	assert_true(Services.save.save_game(&"test"))
	wounds.treat_all()
	assert_true(Services.save.load_game(&"test"))
	assert_true(wounds.has(CombatWounds.FRACTURE))


func test_a_dodge_ends_an_attack_and_lost_control_prevents_one() -> void:
	await open_sandbox("combat/training")
	var melee: MeleeAttacker = MeleeAttacker.of(sandbox.player)
	Input.action_press(&"attack_heavy")
	await seconds(0.3)
	assert_eq(melee.state, MeleeAttacker.State.CHARGE)
	await press(&"dodge")
	assert_eq(melee.state, MeleeAttacker.State.IDLE)
	Input.action_release(&"attack_heavy")
	await seconds(1.0)
	sandbox.player.call(&"set_control_lock", &"test", true)
	await press(&"attack_light")
	assert_false(melee.is_busy())
