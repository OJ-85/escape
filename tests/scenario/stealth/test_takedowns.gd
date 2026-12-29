extends StealthScenario
## Killing somebody unawares, from behind and from a roof, and when it does not work.

const ROOF: Layers.Level = Layers.Level.ROOF
const STREET: Layers.Level = Layers.Level.STREET


func _health(entity: Node2D) -> HealthComponent:
	return HealthComponent.of(entity)


## Puts the player behind somebody who looks the other way.
func _sneak_up(id: StringName, facing_degrees: float = 0.0) -> Node2D:
	await open_sandbox("stealth/range")
	hold_still()
	Input.action_press(&"crouch")
	sandbox.player.position = at_m(-1.0, 0)
	sandbox.player.rotation = 0.0
	var victim: Node2D = await add(id, Vector2.ZERO, facing_degrees)
	await seconds(0.1)
	return victim


func _offered() -> bool:
	var target: Interactable = Interactor.of(sandbox.player).target
	return target != null and target.prompt_key == &"stealth.takedown"


func test_a_takedown_from_behind_kills_quietly() -> void:
	for id: StringName in [&"enemy.husk", &"enemy.fca_trooper"]:
		var victim: Node2D = await _sneak_up(id)
		watch_signals(Events.senses)
		var loudest: Array[float] = [0.0]
		var listen: Callable = func(noise: NoiseEvent) -> void:
			loudest[0] = maxf(loudest[0], noise.radius_m)
		Events.senses.noise_emitted.connect(listen)
		assert_true(_offered(), "%s can be taken down" % id)
		await press(&"interact")
		assert_false((sandbox.player as PlayerController).has_control())
		await seconds(1.0)
		Events.senses.noise_emitted.disconnect(listen)
		assert_true(_health(victim).is_dead(), "%s dies" % id)
		assert_true((sandbox.player as PlayerController).has_control())
		assert_lt(loudest[0], 3.0)
		assert_signal_not_emitted(Events.senses, "player_noticed")
		sandbox.free()


func test_no_takedown_from_the_front_or_on_a_brute_or_a_hunter() -> void:
	await _sneak_up(&"enemy.husk", 180.0)
	assert_false(_offered(), "from the front")
	sandbox.free()
	await _sneak_up(&"enemy.brute")
	assert_false(_offered(), "a brute is too big")
	sandbox.free()
	await _sneak_up(&"enemy.nightjar")
	assert_false(_offered(), "a hunter hears it coming")
	sandbox.free()
	var husk: Infected = await _sneak_up(&"enemy.husk") as Infected
	assert_true(_offered())
	husk.perception.alert_to(sandbox.player)
	husk.set_state(Infected.State.CHASE)
	await wait_physics_frames(3)
	assert_false(_offered(), "it knows")


func test_pain_interrupts_a_takedown() -> void:
	var victim: Node2D = await _sneak_up(&"enemy.husk")
	await press(&"interact")
	_health(sandbox.player).apply_damage(DamageInfo.create(5.0, DamageInfo.BLUNT))
	assert_true((sandbox.player as PlayerController).has_control())
	await seconds(1.5)
	assert_false(_health(victim).is_dead())
	assert_true(watcher(victim).is_hunting(), "now it knows")


# --- From a roof


## Drops from the roof of the traversal course on somebody. Returns them.
func _drop_on(id: StringName) -> Infected:
	await open_sandbox("traversal/roof_course")
	hold_still()
	GameClock.set_time(1, 23.5)
	var player: PlayerController = sandbox.player as PlayerController
	player.place(at_m(48.5, 5.9), ROOF)
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	await seconds(0.1)
	Input.action_press(&"crouch")
	bot.steer(Vector2.RIGHT)
	await seconds(0.1)
	var move: TraversalMove = TraversalComponent.of(player).plan()
	assert_eq(move.kind, TraversalMove.DROP)
	# Without a direction there is no roll, so the fall itself would hurt.
	bot.steer(Vector2.ZERO)
	player.rotation = 0.0
	var victim: Infected = InfectedSystem.current(get_tree()).spawn(id, move.to, STREET)
	await wait_physics_frames(2)
	await press(&"traverse")
	assert_true(
		await bot.wait_until(func() -> bool: return LevelBody.level_of(player) == STREET, 3.0)
	)
	await wait_physics_frames(2)
	return victim


func test_dropping_on_somebody_kills_and_breaks_the_fall() -> void:
	var victim: Infected = await _drop_on(&"enemy.husk")
	assert_true(_health(victim).is_dead())
	assert_eq(_health(sandbox.player).health, 100.0)


func test_dropping_on_a_brute_only_hurts_it() -> void:
	var victim: Infected = await _drop_on(&"enemy.brute")
	assert_false(_health(victim).is_dead())
	assert_lt(_health(victim).health, _health(victim).max_health)
