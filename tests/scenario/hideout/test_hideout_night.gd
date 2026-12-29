extends ScenarioTest
## Night 1, from 23:00 to dawn, with the same three husks each time. Behind boards the player
## lives by mending them. With the doors open the same night kills.

const HUSKS: int = 3
const INNER_DOOR: Vector2 = Vector2(48.0, -48.0)
const HELD_WOOD: StringName = &"item.wood"


func after_each() -> void:
	GameClock.reset()
	super()


func _open_night() -> HideoutSandbox:
	await open_sandbox("hideout")
	Debug.execute("hideout claim")
	GameClock.set_time(1, 23.0)
	GameClock.running = true
	return sandbox as HideoutSandbox


## Through the door between the rooms, because the shortest way to the other room is outside.
func _cross_inside(place: Node2D) -> void:
	var side: float = signf(place.global_position.x - INNER_DOOR.x)
	if signf(bot.player.global_position.x - INNER_DOOR.x) != side:
		await bot.go_to(INNER_DOOR + Vector2(side * 32.0, 0.0), 8.0, 15.0)


func _is_over() -> bool:
	return not GameClock.is_night() or HealthComponent.of(bot.player).is_dead()


func test_the_first_night_is_survived_behind_barricades() -> void:
	var box: HideoutSandbox = await _open_night()
	Debug.execute("hideout board")
	box.besiege(HUSKS)
	var places: Array[HideoutBarricade] = HideoutSystem.current(get_tree()).barricades(
		box.hideout().area.id
	)
	var mended: int = 0
	while not _is_over():
		await bot.seconds(1.0)
		for place: HideoutBarricade in places:
			var health: HealthComponent = HealthComponent.of(place)
			if place.is_built and health.health < health.max_health * 0.5:
				await _cross_inside(place)
				if await bot.use(place, 15.0):
					mended += 1
	gut.p("Mended %d times, wood left %d" % [mended, _wood()])
	assert_false(HealthComponent.of(bot.player).is_dead(), "alive at dawn")
	assert_eq(GameClock.phase(), GameClock.DAWN)
	assert_gt(mended, 0, "the boards were under attack")
	for place: HideoutBarricade in places:
		assert_true(place.is_built, "every barricade still stands")


func test_the_first_night_is_lost_with_the_doors_open() -> void:
	var box: HideoutSandbox = await _open_night()
	for place: HideoutBarricade in HideoutSystem.current(get_tree()).barricades(
		box.hideout().area.id
	):
		if place.host is MapDoor:
			(place.host as MapDoor).open()
	box.besiege(HUSKS)
	while not _is_over():
		await bot.seconds(1.0)
	gut.p("Died at %.1f" % GameClock.hour())
	assert_true(HealthComponent.of(bot.player).is_dead())


func _wood() -> int:
	return InventoryComponent.of(bot.player).count_of(HELD_WOOD)
