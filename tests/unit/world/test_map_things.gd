extends GutTest
## Doors, windows, containers and links on their own, without a map around them.


func before_each() -> void:
	Services.save.reset()


func _thing(type: String, props: Dictionary = {}) -> MapThing:
	var scene: PackedScene = load("res://game/world/things/map_%s.tscn" % type)
	var thing: MapThing = scene.instantiate() as MapThing
	var marker: MapMarker = MapMarker.new()
	marker.type = StringName(type)
	marker.props = props
	thing.map_setup(marker)
	if thing.has_node("Saveable"):
		(thing.get_node("Saveable") as Saveable).save_id = StringName("test.%s" % type)
	add_child_autofree(thing)
	return thing


func _hit(thing: MapThing, amount: float) -> void:
	var info: DamageInfo = DamageInfo.new()
	info.amount = amount
	HealthComponent.of(thing).apply_damage(info)


func _is_solid(thing: MapThing) -> bool:
	return not (thing.get_node("Shape") as CollisionShape2D).disabled


func test_a_door_opens_and_closes() -> void:
	watch_signals(Events.world)
	watch_signals(Events.senses)
	var door: MapDoor = _thing("door", {"axis": "x"}) as MapDoor
	await wait_physics_frames(2)
	assert_true(_is_solid(door))
	assert_true(door.use(null))
	await wait_physics_frames(2)
	assert_false(_is_solid(door))
	assert_signal_emitted_with_parameters(Events.world, "door_changed", [door, true])
	assert_signal_emitted(Events.senses, "noise_emitted")
	assert_true(door.use(null))
	await wait_physics_frames(2)
	assert_true(_is_solid(door))


func test_only_a_shut_door_blocks_the_way() -> void:
	var door: MapDoor = _thing("door", {"axis": "x"}) as MapDoor
	assert_true(door.interactable.blocks_way)
	door.open()
	assert_false(door.interactable.blocks_way)
	door.close()
	door.break_down()
	assert_false(door.interactable.blocks_way)


func test_a_locked_door_opens_only_for_someone_with_the_key() -> void:
	watch_signals(Events.ui)
	var door: MapDoor = _thing("door", {"lock": "simple", "key": "item.key"}) as MapDoor
	assert_false(door.use(null))
	assert_signal_emitted(Events.ui, "toast_requested")
	var give_key: Callable = func(which: MapDoor, _actor: Node) -> void: which.unlock()
	door.world_events().unlock_requested.connect(give_key)
	assert_true(door.use(null))
	door.world_events().unlock_requested.disconnect(give_key)
	assert_true(door.is_open)


func test_paths_through_a_door_cost_more_when_it_is_shut() -> void:
	var door: MapDoor = _thing("door", {"lock": "simple"}) as MapDoor
	var way: NavigationRegion2D = door.get_node("Way") as NavigationRegion2D
	var locked: float = way.enter_cost
	door.unlock()
	var closed: float = way.enter_cost
	door.open()
	assert_gt(locked, closed)
	assert_gt(closed, 0.0)
	assert_eq(way.enter_cost, 0.0)


func test_a_door_breaks_when_its_health_runs_out() -> void:
	var door: MapDoor = _thing("door", {"lock": "simple"}) as MapDoor
	watch_signals(door.world_events())
	_hit(door, 1.0)
	assert_false(door.is_broken)
	_hit(door, 10000.0)
	await wait_physics_frames(2)
	assert_true(door.is_broken)
	assert_false(_is_solid(door))
	assert_false(door.interactable.enabled)
	assert_signal_emitted(door.world_events(), "door_broken")
	assert_false(door.close(), "a broken door cannot be closed")


func test_door_state_survives_a_json_round_trip() -> void:
	var door: MapDoor = _thing("door", {"lock": "simple"}) as MapDoor
	door.unlock()
	door.open()
	_hit(door, 20.0)
	var health: float = HealthComponent.of(door).health
	var state: Dictionary = JSON.parse_string(JSON.stringify(door.save_state()))
	door.close()
	door.lock()
	door.load_state(state)
	assert_true(door.is_open)
	assert_false(door.is_locked)
	assert_eq(HealthComponent.of(door).health, health)


func test_a_window_can_be_smashed_by_hand_or_by_damage() -> void:
	watch_signals(Events.senses)
	var window: MapWindow = _thing("window") as MapWindow
	assert_true(window.interactable.interact(null))
	assert_true(window.is_smashed)
	assert_signal_emit_count(Events.senses, "noise_emitted", 1)
	window.load_state({"smashed": false})
	_hit(window, 10000.0)
	assert_true(window.is_smashed)
	assert_true(_is_solid(window), "the frame still stops walkers")


func test_a_container_reports_who_searches_it() -> void:
	watch_signals(Events.items)
	var props: Dictionary = {"kind": "shelf", "loot": "loot.x"}
	var container: MapContainer = _thing("container", props) as MapContainer
	assert_eq(container.loot(), &"loot.x")
	container.interactable.interact(self)
	assert_signal_emitted_with_parameters(Events.items, "container_opened", [self, container])
	assert_true(container.is_opened)


func test_a_zipline_waits_for_the_traversal_feature() -> void:
	assert_false(_thing("link", {"kind": "zipline", "to": "street"}).interactable.enabled)
	assert_true(_thing("link", {"kind": "ladder", "to": "roof"}).interactable.enabled)


func test_things_use_the_layers_of_their_level() -> void:
	var door: MapDoor = _thing("door") as MapDoor
	LevelBody.of(door).level = Layers.Level.ROOF
	assert_eq(door.collision_layer, Layers.bit(Layers.Category.SOLID, Layers.Level.ROOF))
	var way: NavigationRegion2D = door.get_node("Way") as NavigationRegion2D
	assert_eq(way.navigation_layers, Layers.nav_bit(Layers.NavKind.WALK, Layers.Level.ROOF))
