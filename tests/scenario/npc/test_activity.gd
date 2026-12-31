extends ScenarioTest


func test_work_yields_to_conversation_while_the_world_is_paused() -> void:
	await open_sandbox("npc")
	var people := NpcSystem.current(get_tree())
	people.update()
	var mae := people.find(&"npc.samples.mae")
	var act := mae.activity
	await seconds(.25)
	assert_eq(act.resident.key, &"lean")
	assert_true(await bot.use(mae))
	var stage := DialogueStage.current(get_tree())
	var at := mae.global_position
	var hero := bot.player as Node2D
	var facing := hero.global_rotation
	var hour := GameClock.hour()
	await seconds(.65)
	assert_true(get_tree().paused)
	assert_eq(act.resident.key, &"listen")
	assert_eq(act.visitor.key, &"nod")
	assert_almost_eq(
		angle_difference(
			act.visitor.figure.global_rotation, hero.global_position.angle_to_point(at)
		),
		0.,
		.01
	)
	assert_almost_eq(
		angle_difference(
			act.resident.figure.global_rotation, at.angle_to_point(hero.global_position)
		),
		0.,
		.01
	)
	assert_eq(hero.global_rotation, facing)
	assert_eq(mae.global_position, at)
	assert_eq(GameClock.hour(), hour)
	stage.screen.proceed()
	stage.screen.proceed()
	await seconds(.3)
	assert_eq(act.resident.key, &"talk")
	var hand := act.resident.figure.socket(&"hand_r")
	var rest := hand.global_position
	await seconds(.5)
	assert_gt(hand.global_position.distance_to(rest), .1)
	for i: int in 8:
		if not stage.screen.runner.choices.is_empty() and stage.screen.is_revealed():
			break
		stage.screen.proceed()
	await seconds(.3)
	assert_eq(act.visitor.key, &"talk")
	assert_eq(act.resident.key, &"listen")
	stage.screen.close()
	await seconds(.35)
	assert_false(stage.is_open())
	assert_eq(act.visitor.key, &"")
	assert_eq(act.visitor.figure.rotation, 0.)
	assert_eq(act.resident.key, &"lean")


func test_evening_home_roles_and_followers() -> void:
	await open_sandbox("companions")
	GameClock.set_time(1, 19.)
	var system := CompanionSystem.current(get_tree())
	var id := CompanionWitness.THOLE
	await seconds(.5)
	assert_true(
		await bot.wait_until(
			func() -> bool: return system.find(id).activity.resident.key == &"guard", 8.
		)
	)
	system.give_role(id, CompanionState.REST)
	assert_true(
		await bot.wait_until(
			func() -> bool: return system.find(id).activity.resident.key == &"sit", 8.
		)
	)
	assert_eq(system.find(CompanionWitness.TEO).activity.resident.key, &"")
	GameClock.reset()
