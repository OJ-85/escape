extends InfectedTypesScenario


func test_gas_grows_on_the_same_clock_as_exposure_and_stops_at_the_wall() -> void:
	await open_yard()
	place_player(Vector2(-40, 0))
	var cloud := GasCloud.release(get_tree(), Vector2(40, 0), Layers.Level.STREET)
	var patch := cloud.find_children("*", "HazardPatch", false, false)[0] as HazardPatch
	assert_eq(patch.reach, Units.m(cloud.reach_m()))
	assert_lt(patch.reach, Units.m(cloud.radius_m))
	await seconds(.6)
	assert_almost_eq(patch.reach, Units.m(cloud.reach_m()), .01)
	await seconds(.9)
	assert_eq(patch.reach, Units.m(cloud.radius_m))
	assert_almost_eq(patch.rim[HazardPatch.SPOKES >> 1].x, -24., .02)
	assert_false(cloud.victims().has(player().get_node("Hurtbox")))
	var load_meter := MeterComponent.of(player(), MeterComponent.VIRAL_LOAD)
	load_meter.value = 0.
	place_player(Vector2(82, 0))
	await seconds(.6)
	assert_gt(load_meter.value, 0.)


func test_acid_throws_off_vapour_at_the_point_of_corrosion() -> void:
	await open_yard()
	var pool := AcidPool.spill(get_tree(), player().global_position, Layers.Level.STREET)
	await wait_physics_frames(3)
	var above := pool.find_children("*", "HazardFumes", false, false)
	assert_false(above.is_empty())
	if not above.is_empty():
		assert_lt(
			(above[0] as HazardFumes).global_position.distance_to(player().global_position),
			Units.m(pool.reach_m())
		)
	var patch := pool.find_children("*", "HazardPatch", false, false)[0] as HazardPatch
	assert_almost_eq(patch.reach, Units.m(pool.reach_m()), .01)
