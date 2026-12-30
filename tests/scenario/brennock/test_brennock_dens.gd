extends DenTest
## The three dens of Brennock: each can be broken without waking anybody, and each has a trick.

const HOTEL: StringName = &"den.brennock.hotel"
const SUBWAY: StringName = &"den.brennock.subway"
const HOSPITAL: StringName = &"den.brennock.hospital"


func test_the_laundry_can_be_cleared_unheard() -> void:
	await check_quiet_ways(HOTEL)


func test_the_platforms_can_be_cleared_unheard() -> void:
	await check_quiet_ways(SUBWAY)


func test_the_morgue_can_be_cleared_unheard() -> void:
	await check_quiet_ways(HOSPITAL)


func test_the_chute_ends_softly() -> void:
	await open_den(HOTEL)
	watch_signals(DenEvents.bus())
	await enter(HOTEL, &"chute", "boilers")
	assert_eq(den().unrest.value, 0.0, "nobody hears who falls on the linen")
	assert_eq(awake(), 0)
	assert_true(await sneak_to(heart().global_position), "and it is a way to the heart")


func test_the_train_is_the_way_to_the_other_platform() -> void:
	await open_den(SUBWAY, "depot")
	var map: MapLocation = inside()
	var way_there: Array[Vector2i] = quiet_way(way(&"arcade").global_position)
	assert_false(way_there.is_empty())
	assert_true(way_there.any(func(cell: Vector2i) -> bool: return cell.y == 15), "through a car")
	player().global_position = map.cell_to_world(Vector2i(44, 27))
	assert_true(await bot.use(way(&"arcade"), 5.0))
	await seconds(0.3)
	assert_eq(LevelBody.level_of(player()), Layers.Level.STREET)


func test_the_lift_shaft_leads_down_only() -> void:
	await open_den(HOSPITAL, "chapel")
	var stairs: Vector2 = player().global_position
	var hole: DenDrop = things(DenDrop)[0] as DenDrop
	assert_true(await sneak_to(hole.global_position))
	assert_true(await bot.use(hole, 3.0))
	await seconds(0.3)
	assert_true(den().is_open())
	assert_gt(
		player().global_position.x, hole.global_position.x + Units.m(5.0), "on the level below"
	)
	assert_true(quiet_way(stairs).is_empty(), "the stairs are grown shut")
	for infected: Infected in pack():
		infected.queue_free()
	var plug: DenPlug = _plug_on_the_stairs()
	plug.cut()
	await seconds(0.3)
	assert_false(quiet_way(stairs).is_empty(), "until they are cut free")


func _plug_on_the_stairs() -> DenPlug:
	for plug: Node2D in things(DenPlug):
		if inside().world_to_cell(plug.global_position) == Vector2i(22, 27):
			return plug as DenPlug
	return null
