extends StealthScenario
## Being noticed: times against the table, crouching, cover, noise and the search.

## Creatures look about eight times a second, so no time can be more exact than that.
const TOLERANCE_S: float = 0.2
const NEVER_S: float = 8.0


func _table() -> Array:
	return Content.tuning(&"stealth").table("detection_times")["rows"] as Array


## Seconds until the creature hunts, or -1 when it does not within the limit.
func _time_until_noticed(creature: Node2D, limit: float) -> float:
	var start: int = Engine.get_physics_frames()
	if not await bot.wait_until(func() -> bool: return watcher(creature).is_hunting(), limit):
		return -1.0
	return float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second


func test_detection_times_match_the_table(row: Dictionary = use_parameters(_table())) -> void:
	await open_sandbox("stealth/range")
	hold_still()
	GameClock.set_time(1, row["hour"] as float)
	if row["crouching"] as bool:
		Input.action_press(&"crouch")
	await seconds(0.3)
	var place: Vector2 = Vector2(row["distance_m"] as float, 0.0)
	var creature: Node2D = await add(StringName(row["enemy"] as String), place, 180.0)
	# The first steps towards somebody suspicious would shorten the distance.
	(creature.get(&"speed_modifiers") as Array).append(func() -> float: return 0.0)
	var expected: float = row["seconds"] as float
	var taken: float = await _time_until_noticed(creature, maxf(expected * 2.0, NEVER_S))
	gut.p("%s: %.2f s" % [row, taken])
	assert_almost_eq(taken, expected, TOLERANCE_S, str(row))


func test_low_cover_hides_only_who_crouches() -> void:
	await open_sandbox("stealth/gate")
	hold_still()
	GameClock.set_time(1, 12.0)
	sandbox.player.position = at_m(-9.0, 0)
	var guard: Node2D = await add(&"enemy.scavenger", Vector2(-2, 0), 180.0)
	(guard.get(&"speed_modifiers") as Array).append(func() -> float: return 0.0)
	Input.action_press(&"crouch")
	await seconds(4.0)
	assert_eq(watcher(guard).awareness(), 0.0, "crouched behind the crate")
	Input.action_release(&"crouch")
	assert_gt(await _time_until_noticed(guard, 5.0), 0.0, "standing up behind it")


func test_soft_steps_reach_somebodys_back() -> void:
	await open_sandbox("stealth/range")
	hold_still()
	for id: StringName in [&"enemy.sprinter", &"enemy.scavenger"]:
		sandbox.player.position = at_m(-4, 0)
		var creature: Node2D = await add(id, Vector2.ZERO, 0.0)
		Input.action_press(&"crouch")
		assert_true(await walk_to(at_m(-0.8, 0), 3.0, 6.0))
		assert_false(watcher(creature).is_hunting(), "%s does not notice" % id)
		Input.action_release(&"crouch")
		assert_gt(await _time_until_noticed(creature, 3.0), 0.0, "%s feels one who stands" % id)
		creature.queue_free()
		await wait_physics_frames(2)


func test_crouching_is_slow_and_quiet_and_leaves_no_trace() -> void:
	await open_sandbox("stealth/range")
	var radii: Array[float] = []
	var note: Callable = func(noise: NoiseEvent) -> void:
		if noise.id == &"noise.walk":
			radii.append(noise.radius_m)
	Events.senses.noise_emitted.connect(note)
	Input.action_press(&"crouch")
	bot.steer(Vector2.RIGHT)
	await seconds(2.0)
	var speed: float = Units.to_metres((sandbox.player as PlayerController).velocity.length())
	bot.steer(Vector2.ZERO)
	Input.action_release(&"crouch")
	await seconds(0.2)
	Events.senses.noise_emitted.disconnect(note)
	assert_almost_eq(speed, 2.5 * 0.65, 0.05)
	assert_gt(radii.size(), 0)
	assert_almost_eq(radii[0], 3.0 * 0.35, 0.01)
	assert_almost_eq(NoiseEmitter.of(sandbox.player).radius_scale, 1.0, 0.0001)


func test_noise_makes_them_wary_but_never_certain() -> void:
	await open_sandbox("stealth/range")
	hold_still()
	var creature: Node2D = await add(&"enemy.scavenger", Vector2(5, 0), 0.0)
	for _count: int in 10:
		NoiseEmitter.of(sandbox.player).emit_noise(&"noise.sprint")
	assert_between(watcher(creature).awareness(), 0.2, 0.36)
	assert_false(watcher(creature).is_hunting())
	assert_eq(watcher(creature).mood(), StealthWatcher.Mood.SUSPICIOUS)


func test_they_search_around_before_they_give_up() -> void:
	await open_sandbox("stealth/range")
	hold_still()
	for id: StringName in [&"enemy.sprinter", &"enemy.scavenger"]:
		sandbox.player.position = Vector2.ZERO
		var creature: Node2D = await add(id, Vector2(6, 0), 180.0)
		assert_gt(await _time_until_noticed(creature, 5.0), 0.0)
		sandbox.world.change_level(sandbox.player, Layers.Level.ROOF)
		var hunter: StealthWatcher = watcher(creature)
		assert_true(
			await bot.wait_until(
				func() -> bool: return hunter.mood() == StealthWatcher.Mood.SEARCHING, 20.0
			),
			"%s searches" % id
		)
		assert_eq(hunter.searches_left, 2)
		assert_true(
			await bot.wait_until(func() -> bool: return hunter.searches_left == 0, 45.0),
			"%s looks in more places" % id
		)
		assert_true(
			await bot.wait_until(
				func() -> bool: return hunter.mood() == StealthWatcher.Mood.CALM, 45.0
			),
			"%s calms down" % id
		)
		creature.queue_free()
		sandbox.world.change_level(sandbox.player, Layers.Level.STREET)
		await wait_physics_frames(2)
