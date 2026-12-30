extends DenTest
## The dens of The Stacks: two can be broken without waking anybody, and each has a trick.

const COLD_STORE: StringName = &"den.stacks.cold_store"
const SILOS: StringName = &"den.stacks.grain_silos"
const REFINERY: StringName = &"den.stacks.refinery"


func test_the_freezers_can_be_cleared_unheard() -> void:
	await check_quiet_ways(COLD_STORE)


func test_the_silos_can_be_cleared_unheard() -> void:
	await check_quiet_ways(SILOS)


func test_growth_closes_the_short_ways_between_the_freezers() -> void:
	await open_den(COLD_STORE, "third")
	make_safe()
	for infected: Infected in pack():
		infected.queue_free()
	await seconds(0.2)
	var long_way: int = quiet_way(heart().global_position).size()
	for plug: Node2D in things(DenPlug):
		(plug as DenPlug).cut()
	await seconds(0.3)
	var short_way: int = quiet_way(heart().global_position).size()
	assert_gt(short_way, 0)
	assert_gt(long_way, short_way + 30, "cutting saves a long walk")


func test_the_grain_catches_whoever_slides_down() -> void:
	await open_den(SILOS)
	await enter(SILOS, &"grain", "south")
	make_safe()
	assert_true(await sneak_to(heart().global_position), "and it is a way to the heart")


func test_the_cracking_floor_has_a_flue_and_a_trench() -> void:
	await open_den(REFINERY)
	watch_signals(DenEvents.bus())
	await enter(REFINERY, &"flue")
	assert_signal_not_emitted(DenEvents.bus(), "den_woke", "he does not hear one fall")
	player().global_position = way(&"pipeway").global_position
	await seconds(0.2)
	assert_true(await bot.use(way(&"pipeway"), 2.0))
	await seconds(0.3)
	assert_false(den().is_open())
