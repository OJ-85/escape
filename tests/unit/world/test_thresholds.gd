extends GutTest


func before_each() -> void:
	Services.save.reset()


func _thing(type: String, props: Dictionary = {}) -> MapThing:
	var scene: PackedScene = load("res://game/world/things/map_%s.tscn" % type)
	var thing: MapThing = scene.instantiate() as MapThing
	var marker: MapMarker = MapMarker.new()
	marker.props = props
	marker.type = StringName(type)
	thing.map_setup(marker)
	(thing.get_node("Saveable") as Saveable).save_id = StringName("test.%s" % type)
	add_child_autofree(thing)
	return thing


func _hit(thing: MapThing, amount: float, direction: Vector2) -> void:
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT)
	info.direction = direction
	HealthComponent.of(thing).apply_damage(info)


func test_collision_and_shadow_switch_before_swing_ends() -> void:
	var door := _thing("door", {"axis": "y"}) as MapDoor
	var shadow := door.get_node("Shadow") as LightOccluder2D
	var shape := door.get_node("Shape") as CollisionShape2D
	assert_true(door.open())
	assert_false(shadow.visible)
	assert_almost_eq(door.visual.rotation, PI * .5, .001)
	await wait_physics_frames(2)
	assert_true(shape.disabled)
	assert_true(door.close())
	assert_true(shadow.visible)
	await wait_physics_frames(2)
	assert_false(shape.disabled)
	assert_true(door.open())
	door.load_state(door.save_state())
	assert_almost_eq(door.visual.rotation, 0., .001)
	assert_eq(door.visual.position.round(), Vector2(0, -16))


func test_marks_follow_health_and_lock_survives_reload() -> void:
	var door := _thing("door", {"lock": "simple", "key": "item.shop_key"}) as MapDoor
	assert_eq(
		(door.visual.get_child(0) as Sprite2D).texture, Assets.texture(&"sprite.world.door_metal")
	)
	for i: int in 3:
		_hit(door, HealthComponent.of(door).max_health * .25, Vector2.DOWN)
		assert_eq(door.visual.get_child(0).get_child_count(), 2 + i)
		assert_eq(
			(door.visual.get_child(0).get_child(0) as Sprite2D).texture,
			Assets.texture(&"sprite.world.dent")
		)
	var state: Dictionary = door.save_state()
	door.unlock()
	assert_eq(door.visual.get_child(0).get_child_count(), 3)
	door.load_state(state)
	assert_eq(door.visual.get_child(0).get_child_count(), 4)
	assert_eq(
		(door.visual.get_child(0).get_child(-1) as Sprite2D).texture,
		Assets.texture(&"sprite.world.padlock")
	)


func test_glass_stays_after_particles_leave_and_on_reload() -> void:
	var window := _thing("window") as MapWindow
	_hit(window, 1000., Vector2.UP)
	assert_gt(window.visual.get_child_count(), 5)
	var state: Dictionary = window.save_state()
	window.load_state(state)
	assert_eq(window.visual.get_child_count(), 5)
	assert_eq(
		(window.visual.get_child(0) as Sprite2D).texture,
		Assets.texture(&"sprite.world.window_smashed")
	)
	window.load_state({"smashed": false})
	assert_true(window.interactable.enabled)


func test_debris_uses_local_normal_on_both_axes() -> void:
	var door := _thing("door", {"axis": "y"}) as MapDoor
	assert_eq(ThingMotion.impact(door.visual, Vector2.RIGHT), -1.)
	assert_eq(ThingMotion.impact(door.visual, Vector2.LEFT), 1.)
	_hit(door, 1000., Vector2.LEFT)
	assert_gt(door.visual.get_child_count(), 1)
	door.load_state(door.save_state())
	assert_eq(door.visual.get_child_count(), 1)
	assert_false(door.interactable.enabled)


func test_hit_during_swing_keeps_the_angle_and_motion() -> void:
	var door := _thing("door") as MapDoor
	door.open()
	var tween: Tween = door._look._swing
	tween.pause()
	tween.custom_step(0.13)
	var angle: float = door.visual.rotation
	assert_lt(angle, -.1)
	_hit(door, 40., Vector2.UP)
	assert_eq(door.visual.rotation, angle)
	tween.custom_step(.27)
	tween.custom_step(.08)
	assert_almost_eq(door.visual.rotation, -PI * .5, .001)


func test_boards_strip_and_rebuild_from_health() -> void:
	var panel := Node2D.new()
	add_child_autofree(panel)
	var look := BoardsLook.new()
	look.pose(panel, true, 1.)
	assert_eq(panel.get_child_count(), 3)
	look.pose(panel, true, .55)
	assert_eq(panel.get_child_count(), 4, "two boards plus two splinters")
	look.pose(panel, true, .33, false)
	assert_eq(panel.get_child_count(), 1)
	look.pose(panel, false, 0., false)
	assert_eq(panel.get_child_count(), 0)
