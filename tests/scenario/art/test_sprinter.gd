extends ScenarioTest


func test_burst_and_strikes_stay_on_the_game_clock() -> void:
	await open_sandbox("art/rigs")
	var scene := load("res://game/art/rig/sprinter_rig.tscn") as PackedScene
	var actor := scene.instantiate() as ArtRig
	sandbox.world.add_child(actor)
	actor.set_process(false)
	actor.show_state(Infected.State.CHASE)
	actor.velocity = Vector2.RIGHT * Units.m(6.2)
	for i: int in 60:
		actor.advance(1.0 / 60)
	assert_eq(actor._stance, &"chase")
	assert_lt(actor.socket(&"hand_l").position.x, actor.socket(&"head").position.x)
	actor.velocity = Vector2.ZERO
	actor.show_state(Infected.State.IDLE)
	for i: int in 60:
		actor.advance(1.0 / 60)
	for key: StringName in [&"attack", &"attack_b", &"door", &"leap"]:
		actor.swing(key, .3, .45)
		actor.advance(.2)
		var drawn := _reach(actor)
		actor.advance(.1)
		assert_almost_eq(actor._action_share, actor.def.clips[key].strike, .001, key)
		assert_gt(_reach(actor), drawn, key)
		actor.advance(.46)
		assert_eq(actor._action, &"")


func _reach(actor: ArtRig) -> float:
	return maxf(actor.socket(&"hand_l").position.x, actor.socket(&"hand_r").position.x)
