extends ScenarioTest
## Gavel: its armour, its fall, the mines, and that the fight is won with
## the mines and lost without them.


func _gavel() -> Gavel:
	return get_tree().get_first_node_in_group(Gavel.GROUP) as Gavel


func _health() -> HealthComponent:
	return HealthComponent.of(sandbox.player)


func _open(weapon: String = "fire_axe") -> Gavel:
	await open_sandbox("buffer/gavel")
	Debug.execute("equip %s" % weapon)
	await bot.navigation_settled()
	return _gavel()


func _cell(cell: Vector2i) -> Vector2:
	return (sandbox.get(&"field") as MapLocation).cell_to_world(cell)


func _hit(gavel: Gavel, amount: float) -> float:
	var before: float = gavel.health.health
	gavel.hurtbox.receive(DamageInfo.create(amount, DamageInfo.BLUNT, sandbox.player, &"player"))
	return before - gavel.health.health


func _wait_for(gavel: Gavel, act: Gavel.Act, limit: float = 12.0) -> bool:
	return await bot.wait_until(func() -> bool: return gavel.act == act, limit)


## Free of mines, or beside one.
func _provoke_at(gavel: Gavel, at: Vector2) -> void:
	sandbox.player.global_position = at
	gavel.global_position = at + Vector2(Units.m(5.0), 0)
	gavel.senses.alert_to(sandbox.player)
	await wait_physics_frames(2)


func test_it_is_armoured_in_the_air_and_open_on_the_ground() -> void:
	var gavel: Gavel = await _open()
	_health().invulnerable = true
	await _provoke_at(gavel, _cell(Vector2i(45, 20)))
	var in_the_air: float = _hit(gavel, 20.0)
	assert_true(await _wait_for(gavel, Gavel.Act.DOWN))
	assert_true(gavel.is_open())
	assert_gt(_hit(gavel, 20.0), in_the_air * 8.0)
	assert_true(await _wait_for(gavel, Gavel.Act.FLY), "it gets up again")


func test_whoever_runs_from_the_mark_is_not_hit() -> void:
	var gavel: Gavel = await _open()
	await _provoke_at(gavel, _cell(Vector2i(45, 20)))
	assert_true(await _wait_for(gavel, Gavel.Act.MARK))
	_health().health = _health().max_health
	bot.steer(Vector2.LEFT)
	assert_true(await _wait_for(gavel, Gavel.Act.DOWN))
	bot.steer(Vector2.ZERO)
	# A wound from a bullet before the mark may still bleed a little.
	assert_gt(_health().health, _health().max_health - 5.0, "at a walk")


func test_whoever_stands_still_is_hit_hard() -> void:
	var gavel: Gavel = await _open()
	await _provoke_at(gavel, _cell(Vector2i(45, 20)))
	assert_true(await _wait_for(gavel, Gavel.Act.MARK))
	_health().health = _health().max_health
	assert_true(await _wait_for(gavel, Gavel.Act.DOWN))
	assert_lt(_health().health, _health().max_health * 0.7)
	assert_false(_health().is_dead(), "but once is not the end")


func test_a_mine_under_it_hurts_it_and_keeps_it_down() -> void:
	var gavel: Gavel = await _open()
	_health().invulnerable = true
	var mine: MilitaryMine = get_tree().get_nodes_in_group(MilitaryMine.GROUP)[0]
	await _provoke_at(gavel, mine.global_position + Vector2(0, Units.m(1.2)))
	var before: float = gavel.health.health
	watch_signals(gavel)
	assert_true(await _wait_for(gavel, Gavel.Act.DOWN))
	assert_signal_emitted_with_parameters(gavel, "fell", [true])
	assert_lt(gavel.health.health, before - 80.0)
	await seconds(4.0)
	assert_true(gavel.is_open(), "much longer than after a plain fall")


func test_it_falls_more_often_when_it_is_nearly_done() -> void:
	var gavel: Gavel = await _open()
	_health().invulnerable = true
	await _provoke_at(gavel, _cell(Vector2i(45, 20)))
	gavel.health.health = gavel.health.max_health * 0.3
	assert_true(await _wait_for(gavel, Gavel.Act.RISE))
	assert_true(await _wait_for(gavel, Gavel.Act.FLY))
	assert_true(await _wait_for(gavel, Gavel.Act.MARK, 2.5))


func test_it_repairs_itself_when_the_player_leaves() -> void:
	var gavel: Gavel = await _open()
	gavel.health.health = 100.0
	gavel.senses.forget()
	sandbox.player.global_position = _cell(Vector2i(1, 38))
	_health().invulnerable = true
	await seconds(3.0)
	assert_gt(gavel.health.health, 120.0)


func test_it_can_still_be_fought_after_loading() -> void:
	var gavel: Gavel = await _open()
	_health().invulnerable = true
	gavel.load_state(gavel.save_state())
	await _provoke_at(gavel, _cell(Vector2i(45, 20)))
	var in_the_air: float = _hit(gavel, 20.0)
	assert_true(await _wait_for(gavel, Gavel.Act.DOWN))
	assert_gt(_hit(gavel, 20.0), in_the_air * 8.0)
	gavel.health.apply_damage(DamageInfo.create(10000.0, DamageInfo.FIRE))
	assert_true(gavel.health.is_dead())
	assert_true(QuestLog.current(get_tree()).has_flag(&"buffer.gavel_dead"))


func test_a_bot_that_uses_the_mines_wins() -> void:
	var gavel: Gavel = await _open()
	Debug.execute("give bandage 3")
	gavel.senses.alert_to(sandbox.player)
	var tactics: GavelTactics = GavelTactics.new(bot, gavel)
	var from: int = Engine.get_physics_frames()
	await tactics.run(240.0)
	gut.p(
		(
			"%d falls on mines, %d s"
			% [tactics.falls_on_mines, roundi((Engine.get_physics_frames() - from) / 60.0)]
		)
	)
	assert_false(_health().is_dead(), "the bot lives")
	assert_true(not is_instance_valid(gavel) or gavel.health.is_dead(), "Gavel is down")
	assert_gt(tactics.falls_on_mines, 0)


func test_a_bot_that_only_swings_loses() -> void:
	var gavel: Gavel = await _open()
	gavel.senses.alert_to(sandbox.player)
	assert_false(await bot.fight(gavel, 180.0))
	assert_true(_health().is_dead())
	assert_gt(gavel.health.health, gavel.health.max_health * 0.4)
