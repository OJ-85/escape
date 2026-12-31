extends InfectedTypesScenario


func test_ten_identical_kills_leave_at_least_five_walkable_poses() -> void:
	await open_yard()
	var victims: Array[Infected] = []
	for i: int in 10:
		var actor := await spawn(&"enemy.husk", Vector2(-390, -150 + i * 32))
		kill(actor)
		victims.append(actor)
	await seconds(1.4)
	var poses: Dictionary = {}
	for actor: Infected in victims:
		var look := actor.rig()
		assert_eq(actor.state, Infected.State.DEAD)
		assert_true((actor.get_node("Shape") as CollisionShape2D).disabled)
		assert_false((actor.get_node("Hurtbox") as Hurtbox).enabled)
		assert_false(look.is_processing())
		var foot := look.socket(&"leg_r").position
		poses[foot.round()] = true
	assert_gte(poses.size(), 5)
