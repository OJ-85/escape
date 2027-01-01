extends ScenarioTest


func test_the_hatch_opens_under_the_player_and_recovers_after_a_hit() -> void:
	await open_sandbox("world/pump_house")
	var place := get_tree().get_first_node_in_group(MapLocation.GROUP) as MapLocation
	var at := place.cell_to_world(Vector2i(10, 10))
	sandbox.player.global_position = at
	WorldStreamer.current(get_tree()).load_now(at)
	await seconds(.1)
	var link := TraversalLink.nearest(get_tree(), at, Layers.Level.STREET, 1.)
	assert_not_null(link)
	if link == null:
		return
	assert_eq(link.kind(), &"hatch")
	var lid := link.visual.get_child(1) as Sprite2D
	var traversal := TraversalComponent.of(sandbox.player)
	var move := traversal.plan_link(link)
	assert_true(traversal.perform(move))
	await seconds(.5 * move.seconds)
	assert_lt(lid.scale.x, 0.)
	CombatBody.of(sandbox.player).stagger(.3)
	await seconds(.46)
	assert_almost_eq(lid.scale.x, Units.ART_SCALE, .001)
	assert_eq(LevelBody.level_of(sandbox.player), Layers.Level.STREET)
