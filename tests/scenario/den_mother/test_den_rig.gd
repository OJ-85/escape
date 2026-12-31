extends ScenarioTest


func _open() -> Infected:
	await open_sandbox("dens/school")
	await bot.navigation_settled()
	HealthComponent.of(sandbox.player).invulnerable = true
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node is Infected and (node as Infected).def_id == &"enemy.den_mother":
			return node as Infected
	return null


func test_charge_runs_only_after_the_windup_and_ends_on_the_wall() -> void:
	var mother := await _open()
	var rig := mother.rig() as DenMotherRig
	var mind := mother.behaviour as DenMotherBehaviour
	mother.set_state(Infected.State.IDLE)
	assert_eq(rig._action, &"intro")
	var health := HealthComponent.of(mother)
	health.apply_damage(DamageInfo.create(health.max_health * .7, DamageInfo.FALL))
	await seconds(.2)
	assert_eq(rig._action, &"tear_wiring")
	var place := get_tree().get_nodes_in_group(MapLocation.GROUP)[0] as MapLocation
	mother.global_position = place.cell_to_world(Vector2i(11, 13))
	mother.global_rotation = PI
	mind.start_special()
	assert_eq(rig._action, &"charge_ready")
	assert_eq(rig._only_gait, &"")
	assert_true(await bot.wait_until(mind.is_special_running, 2.0))
	assert_eq(rig._only_gait, &"special")
	assert_true(await bot.wait_until(mind.is_soft, 6.0))
	assert_eq(rig._only_gait, &"")
	assert_eq(rig._action, &"wall_hit")
	assert_eq(rig._stance, &"split")


func test_brood_emerge_on_the_husk_sheet_and_the_mother_holds_her_last_pose() -> void:
	var mother := await _open()
	var health := HealthComponent.of(mother)
	health.apply_damage(DamageInfo.create(health.max_health * .3, DamageInfo.FALL))
	await seconds(.2)
	var count := 0
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if node is Infected and (node as Infected).def_id == &"enemy.den_brood":
			var child := (node as Infected).rig() as DenBroodRig
			assert_eq(child.rig_id, &"rig.husk")
			assert_not_null(child._film)
			assert_lt(child._body.scale.x, child._adult_size.x)
			count += 1
	assert_eq(count, 3)
	health.apply_damage(DamageInfo.create(health.max_health, DamageInfo.FALL))
	var rig := mother.rig() as DenMotherRig
	assert_eq(rig._action, &"death_scene")
	rig.advance(3.)
	assert_almost_eq(rig._action_share, .5, .01)
	rig.advance(4.)
	assert_eq(rig._action, &"death_scene")
