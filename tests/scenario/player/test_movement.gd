extends ScenarioTest


func test_roll_goes_backwards_without_rotating_the_player() -> void:
	await open_sandbox("player/course")
	var player := sandbox.player as PlayerController
	var rig := player.get_node("Visual") as ArtRig
	var aim := player.global_rotation
	Input.action_press(&"dodge")
	await seconds(.16)
	Input.action_release(&"dodge")
	assert_eq(rig._action, &"dodge")
	assert_almost_eq(absf(angle_difference(aim, rig.global_rotation)), PI, .05)
	assert_almost_eq(player.global_rotation, aim, .001)
	await seconds(.3)
	assert_ne(rig._action, &"dodge")
	assert_almost_eq(rig.rotation, 0.0, .001)


func test_reversing_a_sprint_plants_a_foot() -> void:
	await open_sandbox("player/course")
	var rig := sandbox.player.get_node("Visual") as ArtRig
	Input.action_press(&"sprint")
	Input.action_press(&"move_right")
	await seconds(.45)
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	await seconds(.32)
	assert_eq(rig._action, &"turn_fast")
	Input.action_release(&"move_left")
	Input.action_release(&"sprint")


func test_wounded_and_winded_postures_release() -> void:
	await open_sandbox("player/course")
	var player := sandbox.player as PlayerController
	var rig := player.get_node("Visual") as ArtRig
	var health := HealthComponent.of(player)
	health.health = health.max_health * .2
	await seconds(.1)
	assert_eq(rig._stance, &"crouch")
	assert_gt(rig.rotation, .1)
	health.health = health.max_health
	player.stamina.drain(1000)
	await seconds(.1)
	assert_eq(rig._stance, &"crouch")
	assert_lt(absf(rig.rotation), .1)
	MeterComponent.of(player, MeterComponent.STAMINA).value = 100
	await seconds(.1)
	assert_ne(rig._stance, &"crouch")
	assert_almost_eq(rig.rotation, 0.0, .001)
