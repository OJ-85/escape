extends DenTest
## Dens: in and out, cleared quietly, woken by noise, and kept by a save.

const CLINIC: StringName = &"den.millrace.clinic"
const STATION: StringName = &"den.millrace.station"


func _open() -> void:
	await open_den(CLINIC, "boiler")


func test_the_way_in_and_out() -> void:
	await open_sandbox("dens/clinic")
	var stairs: Vector2 = player().global_position
	assert_eq(LevelBody.level_of(player()), Layers.Level.BELOW)
	assert_true(den().is_open())
	await bot.navigation_settled()
	assert_true(await bot.use(TraversalLink.nearest(get_tree(), stairs, Layers.Level.BELOW, 64.0)))
	assert_true(
		await bot.wait_until(
			func() -> bool: return LevelBody.level_of(player()) == Layers.Level.STREET, 5.0
		)
	)
	await seconds(0.3)
	assert_false(den().is_open(), "the inside goes away")
	assert_eq(pack().size(), 0, "and the pack with it")
	assert_lt(player().global_position.distance_to(Vector2.ZERO), Units.m(2.0))
	assert_true(await bot.use(things(DenEntrance)[0]))
	await seconds(0.3)
	assert_true(den().is_open(), "down again by the stairs")
	assert_gt(pack().size(), 0)


func test_the_air_is_foul_until_the_den_is_dead() -> void:
	await _open()
	var viral: MeterComponent = MeterComponent.of(player(), MeterComponent.VIRAL_LOAD)
	await seconds(4.0)
	assert_gt(viral.value, 0.1)
	for infected: Infected in pack():
		HealthComponent.of(infected).apply_damage(DamageInfo.create(10000.0, DamageInfo.FALL))
	den().break_den()
	await seconds(0.5)
	assert_true(den().state_of(CLINIC).is_cleared)
	var before: float = viral.value
	await seconds(2.0)
	assert_almost_eq(viral.value, before, 0.001)


func test_a_den_is_cleared_by_stealth() -> void:
	await _open()
	watch_signals(DenEvents.bus())
	assert_true(await sneak_to(heart().global_position))
	assert_eq(awake(), 0, "unheard")
	assert_true(await bot.use(heart()))
	await seconds(0.5)
	assert_signal_emitted(DenEvents.bus(), "den_cleared")
	assert_signal_not_emitted(DenEvents.bus(), "den_woke")
	assert_eq(den().pack_left(), 0, "they died asleep")
	assert_eq(HealthComponent.of(player()).health, 100.0)
	assert_gt(InventoryComponent.of(player()).count_of(&"item.bloom"), 0)


func test_the_clinic_can_be_cleared_unheard_wherever_the_heart_lies() -> void:
	await check_quiet_ways(CLINIC)


func test_the_station_can_be_cleared_unheard_wherever_the_heart_lies() -> void:
	await check_quiet_ways(STATION)


func test_noise_wakes_the_den() -> void:
	await _open()
	HealthComponent.of(player()).invulnerable = true
	watch_signals(DenEvents.bus())
	assert_eq(awake(), 0)
	NoiseEmitter.of(player()).emit_noise(&"noise.gunshot")
	await seconds(0.2)
	assert_signal_emitted(DenEvents.bus(), "den_woke")
	assert_gt(awake(), 5, "all but those that lie in wait")
	assert_true(
		await bot.wait_until(
			func() -> bool:
				return pack().any(
					func(infected: Infected) -> bool: return infected.state == Infected.State.ATTACK
				),
			40.0
		),
		"and they find the player"
	)
	den().break_den()
	assert_gt(den().pack_left(), 3, "cutting the heart does not kill those that are awake")
	assert_false(den().state_of(CLINIC).is_cleared)


func test_a_breaker_brings_light_and_trouble() -> void:
	await _open()
	var breaker: DenBreaker = things(DenBreaker)[0] as DenBreaker
	assert_true(await bot.use(breaker))
	assert_true(den().is_lit(breaker.global_position), "light")
	assert_gt(awake(), 0, "it wakes who sleeps in it")
	assert_gt(den().unrest.value, 0.0, "and it is loud")
	await seconds(Content.tuning(&"dens").number("breaker.lit_seconds") + 0.2)
	assert_false(den().is_lit(breaker.global_position), "it trips")


func test_a_save_inside_a_den_opens_there_again() -> void:
	await _open()
	den().state_of(CLINIC).is_broken = true
	var at: Vector2 = player().global_position
	var saved: Dictionary = JSON.parse_string(JSON.stringify(den().save_state()))
	den().load_state(saved)
	await seconds(0.3)
	assert_true(den().is_open())
	assert_true(den().state_of(CLINIC).is_broken)
	assert_eq(player().global_position, at)
	assert_gt(pack().size(), 0)
