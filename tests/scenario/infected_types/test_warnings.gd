extends InfectedTypesScenario
## What can be seen before a blow and a special attack, for those who cannot hear them.


## Seconds between the moment a blow turns dangerous and the hand's furthest reach.
func _lag(id: StringName) -> float:
	var foe: Infected = await spawn(id, player().global_position + Vector2(Units.m(1.0), 0), PI)
	foe.perception.alert_to(player())
	foe.set_state(Infected.State.ATTACK)
	var box: Hitbox = foe.get_node("Hitbox") as Hitbox
	var hand: Node2D = foe.rig().socket(&"hand_r")
	var clock: float = 0.0
	var danger_at: float = -1.0
	var reach_at: float = 0.0
	var reach: float = -INF
	while foe.state == Infected.State.ATTACK and clock < 3.0:
		await get_tree().physics_frame
		clock += 1.0 / 60.0
		foe.rig().advance(0.0)
		if box.is_active() and danger_at < 0.0:
			danger_at = clock
		if hand.position.x > reach:
			reach = hand.position.x
			reach_at = clock
	foe.queue_free()
	assert_gt(danger_at, 0.0, "%s struck" % id)
	return reach_at - danger_at


func test_blows_land_when_the_picture_says_so() -> void:
	await open_yard()
	health_of(player()).max_health = 9999.0
	health_of(player()).health = 9999.0
	for id: StringName in [&"enemy.husk", &"enemy.sprinter", &"enemy.brute", &"enemy.shrieker"]:
		assert_almost_eq(await _lag(id), 0.0, 0.07, String(id))


func test_a_charge_shows_its_way_and_then_keeps_to_it() -> void:
	await open_yard()
	var brute: Infected = await spawn(&"enemy.brute", Vector2(-200, 0), PI)
	hunt(brute)
	var mind: InfectedTypeBehaviour = brute.behaviour as InfectedTypeBehaviour
	var mark: ChargeMark = brute.find_children("*", "ChargeMark", false, false)[0]
	assert_false(mark.is_shown())
	assert_true(await bot.wait_until(func() -> bool: return mark.is_shown(), 2.0))
	assert_gt(mark.length(), Units.m(3.0))
	assert_true(await bot.wait_until(mind.is_aim_fixed, 2.0))
	var way: float = brute.global_rotation
	place_player(player().global_position + Vector2(0, 160))
	assert_true(await bot.wait_until(mind.is_special_running, 1.0))
	assert_almost_eq(angle_difference(way, brute.global_rotation), 0.0, 0.02)
	await seconds(0.8)
	assert_eq(health_of(player()).health, 100.0, "one step aside is enough")
	assert_false(mark.is_shown())


func test_a_scream_can_be_seen() -> void:
	await open_yard()
	var foe: Infected = await spawn(&"enemy.shrieker", player().global_position + Vector2(200, 0))
	hunt(foe)
	var mind: InfectedTypeBehaviour = foe.behaviour as InfectedTypeBehaviour
	var mark: ScreamMark = foe.find_children("*", "ScreamMark", false, false)[0]
	assert_true(await bot.wait_until(func() -> bool: return mind.special_share() > 0.3, 3.0))
	assert_true(mark.is_shown(), "while it draws breath")
	assert_true(await bot.wait_until(mind.is_special_running, 2.0))
	assert_true(mark.is_shown(), "and while it screams")
	foe.stagger(0.5)
	await seconds(0.1)
	assert_false(mark.is_shown(), "a stagger ends it")


func test_a_bloater_swells_before_it_bursts() -> void:
	await open_yard()
	var foe: Infected = await spawn(&"enemy.bloater", player().global_position + Vector2(90, 0), PI)
	var health: HealthComponent = health_of(foe)
	health.health = health.max_health * 0.2
	hunt(foe)
	var mind: InfectedTypeBehaviour = foe.behaviour as InfectedTypeBehaviour
	assert_true(await bot.wait_until(func() -> bool: return mind.special_share() > 0.6, 5.0))
	assert_gt(foe.rig().scale.x, 1.15)
	foe.stagger(0.5)
	await seconds(0.1)
	assert_almost_eq(foe.rig().scale.x, 1.0, 0.01, "a stagger lets the air out")
