extends StealthScenario
## A gate under a lamp, watched by two husks. The only way past them is to draw them away.

var _noticed: int = 0


func _open() -> Array[Node2D]:
	await open_sandbox("stealth/gate")
	hold_still()
	_noticed = 0
	Events.senses.player_noticed.connect(_on_noticed)
	return [
		await add(&"enemy.husk", Vector2(1.5, -1), 180.0),
		await add(&"enemy.husk", Vector2(1.5, 1), 180.0),
	]


func after_each() -> void:
	if Events.senses.player_noticed.is_connected(_on_noticed):
		Events.senses.player_noticed.disconnect(_on_noticed)
	super()


func _on_noticed(_by: Node) -> void:
	_noticed += 1


func _throw(item: String, to: Vector2) -> void:
	Debug.execute("give %s" % item)
	Debug.execute("equip %s" % item)
	Input.action_press(&"block")
	bot.aim_at(to)
	await seconds(0.5)
	await press(&"attack_light")
	Input.action_release(&"block")
	bot.stop_aiming()


func test_walking_through_the_gate_gets_the_player_noticed() -> void:
	await _open()
	Input.action_press(&"crouch")
	assert_true(await bot.go_to(at_m(-5, 2.5)))
	await walk_to(at_m(4, 0), 8.0, 8.0)
	assert_gt(_noticed, 0)


func test_a_lure_opens_the_way_and_nobody_sees_the_player(
	item: String = use_parameters(["bottle", "firecrackers"])
) -> void:
	var guards: Array[Node2D] = await _open()
	Input.action_press(&"crouch")
	assert_true(await bot.go_to(at_m(-9.5, 0)), "behind the crate")
	await _throw(item, at_m(0, 9.5))
	assert_true(
		await bot.wait_until(
			func() -> bool:
				return guards.all(func(guard: Node2D) -> bool: return guard.position.y > Units.m(6)),
			15.0
		),
		"both go to look, now at %s and %s" % [guards[0].position, guards[1].position]
	)
	assert_true(await bot.go_to(at_m(6, -3), 8.0, 20.0), "through the gate")
	assert_eq(_noticed, 0, "unseen")
	assert_gt(sandbox.player.position.x, Units.m(5))
