extends ScenarioTest

var _player: PlayerController
var _rig: ArtRig
var _traversal: TraversalComponent


func _stand(cell: Vector2, level: Layers.Level) -> void:
	await open_sandbox("traversal/roof_course")
	_player = sandbox.player as PlayerController
	_player.place((cell + Vector2.ONE * .5) * Units.PER_METRE, level)
	WorldStreamer.current(get_tree()).load_now(_player.global_position)
	_rig = _player.get_node("Visual") as ArtRig
	_traversal = TraversalComponent.of(_player)
	await seconds(.1)
	_player.rotation = 0


func test_takeoff_leaves_the_shadow_and_landing_is_on_the_control_tick() -> void:
	await _stand(Vector2(12, 6), Layers.Level.ROOF)
	var move := _traversal.plan()
	assert_eq(move.kind, TraversalMove.JUMP)
	var size := _rig._shadow.scale
	assert_true(_traversal.perform(move))
	await seconds(move.seconds * .5)
	assert_false(_player.has_control())
	assert_eq(_rig._action, &"jump")
	assert_gt(_rig.scale.x, 1.25)
	assert_lt(_rig._shadow.global_position.distance_to(_player.global_position), .01)
	assert_gt(_rig.global_position.distance_to(_player.global_position), Units.m(.5))
	await _traversal.finished
	assert_true(_player.has_control())
	assert_eq(_rig._action, &"land")
	assert_eq(_rig._action_share, 0.0)
	assert_eq(_rig.position, Vector2.ZERO)
	assert_eq(_rig._shadow.scale, size)
	assert_eq(_rig._shadow.position, Vector2.ZERO)
	assert_true(_rig.is_processing())
	await get_tree().process_frame


func test_a_stationary_pipe_moves_both_arms_and_a_hit_releases_it() -> void:
	await _stand(Vector2(3, 6), Layers.Level.STREET)
	var move := _traversal.plan()
	move.to = move.from
	assert_eq(move.kind, TraversalMove.CLIMB)
	assert_true(_traversal.perform(move))
	await seconds(.15)
	var arm := _rig.socket(&"hand_l").position
	var other := _rig.socket(&"hand_r").position
	await seconds(.18)
	assert_gt(_rig.socket(&"hand_l").position.distance_to(arm), .2)
	assert_gt(_rig.socket(&"hand_r").position.distance_to(other), .2)
	assert_eq(_rig._only_gait, &"climb")
	CombatBody.of(_player).stagger(.3)
	await get_tree().process_frame
	assert_eq(_rig._only_gait, &"")
	assert_eq(_rig._action, &"slip")
	assert_eq(_rig.scale, Vector2.ONE)
	assert_true(_rig.is_processing())


func test_an_exhausted_vault_uses_both_hands() -> void:
	await _stand(Vector2(10, 13), Layers.Level.STREET)
	_player.rotation = PI * .5
	var move := _traversal.plan()
	assert_eq(move.kind, TraversalMove.VAULT)
	MeterComponent.of(_player, MeterComponent.STAMINA).value = 0
	assert_true(_traversal.perform(move))
	assert_eq(_rig._action, &"vault_slow")
	await _traversal.finished
	assert_true(_player.has_control())
	await get_tree().process_frame
