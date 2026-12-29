extends HumansScenario
## Troopers work together: they call, take cover, and go around somebody who hides.


func _trooper(at_m: Vector2) -> Human:
	return add(&"enemy.fca_trooper", at_m) as Human


## Whether a trooper sees the player from well to the side of where another one stands.
func _is_flanked(squad: Array[Human]) -> bool:
	var at: Vector2 = sandbox.player.global_position
	for one: Human in squad:
		for other: Human in squad:
			var angle: float = absf(
				angle_difference(
					at.angle_to_point(one.global_position), at.angle_to_point(other.global_position)
				)
			)
			if one.senses.sees_target and angle > deg_to_rad(60.0):
				return true
	return false


func test_a_squad_flanks_a_bot_in_cover() -> void:
	await open_sandbox("humans/yard")
	# The bot stands behind the wall in the middle, which the squad cannot see through.
	player_health().invulnerable = true
	sandbox.player.global_position = Vector2(-256, -110)
	var squad: Array[Human] = [
		_trooper(Vector2(2, -2)), _trooper(Vector2(3, 0)), _trooper(Vector2(3, 2))
	]
	assert_true(
		await until(func() -> bool: return squad[0].state == Human.State.FIGHT, 4.0), "noticed"
	)
	assert_true(await bot.walk_to(Vector2(-310, -40)), "the bot gets behind the wall")
	await seconds(0.3)
	assert_false(squad.any(func(it: Human) -> bool: return it.senses.sees_target), "it hides")
	assert_true(
		await until(func() -> bool: return _is_flanked(squad), 12.0),
		"somebody comes around the wall"
	)
	assert_true(
		squad.any(func(it: Human) -> bool: return it.brain.gunplay.flank_side == 0.0),
		"while somebody holds the front"
	)
	var before: float = Engine.get_physics_frames()
	var hits: Array[Node] = []
	var health: HealthComponent = player_health()
	health.invulnerable = false
	health.damaged.connect(func(info: DamageInfo) -> void: hits.append(info.source))
	assert_true(await until(func() -> bool: return not hits.is_empty(), 6.0), "and shoots")
	gut.p("hit after %d frames" % (Engine.get_physics_frames() - before))


func test_a_call_brings_the_others_unless_it_is_cut_short() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(0, 0)
	var caller: Human = _trooper(Vector2(4, 0))
	var mate: Human = _trooper(Vector2(12, 6))
	mate.global_rotation = 0.0
	assert_true(await until(func() -> bool: return caller.state == Human.State.FIGHT, 4.0))
	assert_eq(mate.state, Human.State.IDLE, "the call takes a moment")
	caller.health.apply_damage(DamageInfo.create(500.0, DamageInfo.FALL))
	await seconds(1.5)
	assert_ne(mate.state, Human.State.FIGHT, "nobody called")
	var second: Human = _trooper(Vector2(4, 0))
	assert_true(await until(func() -> bool: return second.squad != null, 5.0))
	assert_eq(mate.state, Human.State.FIGHT)
	assert_eq(mate.squad, second.squad)


func test_a_trooper_fights_from_behind_a_wall() -> void:
	await open_sandbox("humans/yard")
	player_health().invulnerable = true
	sandbox.player.global_position = Vector2(-64, 0)
	var trooper: Human = _trooper(Vector2(5, -2))
	var hidden: Callable = func() -> bool:
		return trooper.brain.gunplay.step == HumanGunplay.Step.COVERED
	assert_true(await until(hidden, 8.0), "it takes cover")
	var clear: bool = SightQuery.is_clear(
		trooper, trooper.global_position, sandbox.player.global_position, Layers.Level.STREET
	)
	assert_false(clear, "out of the player's sight")
	var rounds: int = trooper.gun.rounds
	assert_true(await until(func() -> bool: return trooper.gun.rounds < rounds, 6.0), "it shoots")


func test_a_torch_goes_on_in_the_dark_and_gives_the_player_away() -> void:
	await open_sandbox("humans/yard")
	GameClock.set_time(1, 23.5)
	sandbox.player.global_position = Vector2(-64, 0)
	var trooper: Human = _trooper(Vector2(5, 0))
	trooper.brain._timer = 100.0
	await seconds(0.7)
	var torch: HumanTorch = trooper.find_children("*", "HumanTorch", true, false)[0] as HumanTorch
	assert_true(torch.enabled)
	assert_true(await until(func() -> bool: return trooper.state == Human.State.FIGHT, 6.0))
	var in_the_beam: float = LightSensor.of(sandbox.player).exposure
	GameClock.set_time(1, 12.0)
	await seconds(0.7)
	assert_false(torch.enabled)
	assert_gt(in_the_beam, 0.15)


func test_the_containment_authority_leaves_friends_alone_until_they_shoot() -> void:
	await open_sandbox("humans/yard")
	sandbox.player.global_position = Vector2(0, 0)
	Factions.current(get_tree()).change(&"faction.fca", 100)
	var one: Human = _trooper(Vector2(4, 0))
	var two: Human = _trooper(Vector2(5, 2))
	await seconds(2.0)
	assert_eq(one.state, Human.State.IDLE)
	one.health.apply_damage(DamageInfo.create(5.0, DamageInfo.PIERCE, sandbox.player, &"player"))
	assert_true(await until(func() -> bool: return two.state == Human.State.FIGHT, 4.0))
