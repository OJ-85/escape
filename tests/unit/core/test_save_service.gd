extends GutTest
## The save contract, on the in-memory service.

const BEACON: String = "res://game/example_feature/example_beacon.tscn"

var _world: WorldRoot = null


func before_each() -> void:
	Services.save.reset()
	_world = WorldRoot.new()
	add_child_autofree(_world)


func after_each() -> void:
	_world.free()
	Services.save.reset()
	GameClock.reset()


func _spawn(id: StringName, respawn: bool = false) -> ExampleBeacon:
	var beacon: ExampleBeacon = (load(BEACON) as PackedScene).instantiate() as ExampleBeacon
	var saveable: Saveable = beacon.get_node("Saveable") as Saveable
	saveable.save_id = id
	saveable.respawn_scene = BEACON if respawn else ""
	_world.spawn(beacon, Vector2(10, 20), Layers.Level.ROOF)
	return beacon


func _live_beacons() -> Array[ExampleBeacon]:
	var result: Array[ExampleBeacon] = []
	for node: Node in _world.find_children("*", "ExampleBeacon", true, false):
		result.append(node as ExampleBeacon)
	return result


func test_entities_made_during_play_come_back() -> void:
	_spawn(&"made", true).switch()
	Services.save.save_game(&"a")
	_live_beacons()[0].free()
	Services.save.load_game(&"a")
	assert_eq(_live_beacons().size(), 1)
	var beacon: ExampleBeacon = _live_beacons()[0]
	assert_true(beacon.lit)
	assert_eq(beacon.position, Vector2(10, 20))
	assert_eq(LevelBody.level_of(beacon), Layers.Level.ROOF)


func test_entities_made_during_play_survive_a_second_save() -> void:
	_spawn(&"made", true)
	Services.save.save_game(&"a")
	_live_beacons()[0].free()
	Services.save.load_game(&"a")
	Services.save.save_game(&"b")
	_live_beacons()[0].free()
	Services.save.load_game(&"b")
	assert_eq(_live_beacons().size(), 1)


func test_entities_made_after_the_save_go_away() -> void:
	_spawn(&"kept", true)
	Services.save.save_game(&"a")
	_spawn(&"later", true)
	Services.save.load_game(&"a")
	await wait_physics_frames(2)
	assert_eq(_live_beacons().size(), 1)


func test_destroyed_entities_stay_away() -> void:
	var beacon: ExampleBeacon = _spawn(&"taken")
	(beacon.get_node("Saveable") as Saveable).mark_destroyed()
	beacon.free()
	Services.save.save_game(&"a")
	Services.save.reset()
	Services.save.load_game(&"a")
	_spawn(&"taken")
	await wait_physics_frames(2)
	assert_eq(_live_beacons().size(), 0)


func test_clock_is_saved() -> void:
	GameClock.set_time(5, 22.0)
	Services.save.save_game(&"a")
	GameClock.reset()
	Services.save.load_game(&"a")
	assert_eq(GameClock.day(), 5)
	assert_almost_eq(GameClock.hour(), 22.0, 0.001)


func test_missing_slot_is_refused() -> void:
	assert_false(Services.save.load_game(&"nothing"))
	assert_false(Services.save.has_slot(&"nothing"))


func test_generated_ids_differ() -> void:
	assert_ne(Saveable.make_id("drop"), Saveable.make_id("drop"))
