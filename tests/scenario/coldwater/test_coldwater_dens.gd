extends DenTest
## The dens of Coldwater: two can be broken without a fight, by whoever goes slowly, and the mine
## has more than one way in.

const CREAMERY: StringName = &"den.coldwater.creamery"
const SAWMILL: StringName = &"den.coldwater.sawmill"
const MINE: StringName = &"den.coldwater.mine"


func test_the_cold_store_can_be_cleared_unheard() -> void:
	await check_quiet_ways(CREAMERY)


func test_the_sawmill_cellar_can_be_cleared_unheard() -> void:
	await check_quiet_ways(SAWMILL)


func test_the_quiet_way_through_the_cold_store_goes_round_the_cantor() -> void:
	await open_den(CREAMERY, "east")
	var cantor: Infected = null
	for infected: Infected in pack():
		if infected.def_id == &"enemy.cantor":
			cantor = infected
	assert_not_null(cantor)
	var way_there: Array[Vector2i] = quiet_way(heart().global_position)
	assert_false(way_there.is_empty())
	for cell: Vector2i in way_there:
		var far: float = inside().cell_to_world(cell).distance_to(cantor.global_position)
		assert_gt(far, Units.m(6.0))


func test_the_sawdust_catches_whoever_slides_down() -> void:
	await open_den(SAWMILL)
	await enter(SAWMILL, &"chute", "spring")
	assert_eq(den().unrest.value, 0.0)
	assert_true(await sneak_to(heart().global_position), "and leads on to the heart")


func test_the_mine_has_an_air_shaft_and_an_adit() -> void:
	await open_den(MINE)
	watch_signals(DenEvents.bus())
	await enter(MINE, &"air_shaft")
	assert_signal_not_emitted(DenEvents.bus(), "den_woke", "it does not hear one fall")
	player().global_position = way(&"adit").global_position
	await seconds(0.2)
	assert_true(await bot.use(way(&"adit"), 2.0))
	await seconds(0.3)
	assert_false(den().is_open())
	assert_true(&"adit" in den().state_of(MINE).opened)
