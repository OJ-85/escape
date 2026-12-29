extends ScenarioTest
## The infected have bodies: nobody strolls through them, and hits hold up their blows.

const START: Vector2 = Vector2(-800, -400)
const ROW: int = 7


func _place(at: Vector2, count: int, state: Infected.State = Infected.State.CHASE) -> void:
	Debug.execute("infected kill")
	(bot.player as PlayerController).place(START, Layers.Level.STREET)
	await seconds(0.2)
	for index: int in count:
		var spot: Vector2 = Vector2(
			floorf(float(index) / ROW) * 24.0, (index % ROW - ROW / 2.0) * 24.0
		)
		var infected: Infected = InfectedSystem.current(get_tree()).spawn(
			&"enemy.husk", at + (spot if count > 1 else Vector2.ZERO), Layers.Level.STREET
		)
		if state == Infected.State.CHASE:
			infected.perception.alert_to(bot.player)
			infected.set_state(state)


func _seconds_for_the_way(count: int) -> float:
	await open_sandbox("infected/yard")
	GameClock.set_time(1, 23.0)
	Debug.execute("god")
	await _place(START + Vector2(130, 0), count)
	var frames: int = 0
	while bot.player.global_position.x < START.x + 260.0 and frames < 900:
		bot.steer(Vector2.RIGHT)
		await get_tree().physics_frame
		frames += 1
	Bot.let_go()
	return frames / 60.0


func test_a_row_of_infected_slows_the_player_but_never_for_good() -> void:
	var free_way: float = await _seconds_for_the_way(0)
	sandbox.free()
	var crowded: float = await _seconds_for_the_way(ROW * 2)
	assert_gt(crowded, free_way * 1.3)
	assert_lt(crowded, 14.0, "there is a way out")


func test_bodies_do_not_overlap_for_long() -> void:
	await open_sandbox("infected/yard")
	Debug.execute("god")
	await _place(START + Vector2(4, 0), 1)
	await seconds(1.0)
	var infected: Infected = null
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected = node as Infected
	assert_gt(infected.global_position.distance_to(bot.player.global_position), 18.0)


func test_a_light_hit_holds_up_a_blow_but_not_for_ever() -> void:
	await open_sandbox("infected/yard")
	Debug.execute("god")
	await _place(START + Vector2(30, 0), 1)
	var husk: Infected = null
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		husk = node as Infected
	husk.set_state(Infected.State.ATTACK)
	husk.delay_attack(10.0)
	await seconds(husk.def.attack_windup_s + 0.15)
	var hitbox: Hitbox = husk.get_node("Hitbox") as Hitbox
	assert_false(hitbox.is_active(), "it would have struck by now")
	assert_true(await bot.wait_until(func() -> bool: return hitbox.is_active(), 0.5))
