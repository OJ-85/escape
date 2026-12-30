extends ScenarioTest
## The rooftop course, and every move with a case in which it must not work.
## Cells are those of content/locations/_sandbox/roof_course.map.

const ROOF: Layers.Level = Layers.Level.ROOF
const STREET: Layers.Level = Layers.Level.STREET
## Seconds for the whole course, from the foot of the pipe to the street beyond.
const PAR_SECONDS: float = 12.0

var _tuning: TuningTable = Content.tuning(&"traversal")
var _player: PlayerController = null
var _traversal: TraversalComponent = null
var _done: Array[StringName] = []
var _refusals: Array[StringName] = []


func before_each() -> void:
	_done.clear()
	_refusals.clear()
	await open_sandbox("traversal/roof_course")
	_player = sandbox.player as PlayerController
	_traversal = TraversalComponent.of(_player)
	WorldStreamer.current(get_tree()).load_now(_player.global_position)
	_traversal.finished.connect(func(move: TraversalMove) -> void: _done.append(move.kind))
	_traversal.refused.connect(func(move: TraversalMove) -> void: _refusals.append(move.refusal))


func after_each() -> void:
	_tuning.clear_overrides()
	Content.tuning(&"player").clear_overrides()
	super()


func _cell(x: float, y: float) -> Vector2:
	return (Vector2(x, y) + Vector2.ONE * 0.5) * Units.PER_METRE


func _stand(x: float, y: float, level: Layers.Level) -> void:
	_player.place(_cell(x, y), level)
	WorldStreamer.current(get_tree()).load_now(_player.global_position)
	await seconds(0.1)


func _level() -> Layers.Level:
	return LevelBody.level_of(_player)


func _stamina() -> MeterComponent:
	return MeterComponent.of(_player, MeterComponent.STAMINA)


func _idle() -> bool:
	return await bot.wait_until(func() -> bool: return not _traversal.is_moving(), 8.0)


## Holds a direction, presses the button and waits for the move to end.
func _traverse(direction: Vector2) -> void:
	bot.steer(direction)
	await seconds(0.1)
	await press(&"traverse")
	assert_true(await _idle())
	bot.steer(Vector2.ZERO)
	await seconds(0.05)


# --- The course


func test_the_bot_runs_the_course_under_par() -> void:
	var tiers: Array[int] = []
	var note: Callable = func(tier: int) -> void: tiers.append(tier)
	Events.player.flow_tier_changed.connect(note)
	var start: int = Engine.get_physics_frames()
	Input.action_press(&"sprint")
	assert_true(await walk_to(_cell(2.6, 6), 10.0))
	await _traverse(Vector2.RIGHT)
	assert_eq(_level(), ROOF, "up the pipe")
	assert_true(await walk_to(_cell(6.8, 6), 8.0))
	await _traverse(Vector2.RIGHT)
	assert_gt(_player.global_position.x, _cell(8.5, 6).x, "over the low wall")
	assert_true(await walk_to(_cell(12, 6), 8.0))
	await _traverse(Vector2.RIGHT)
	assert_gt(_player.global_position.x, _cell(17.5, 6).x, "across the first gap")
	assert_true(await walk_to(_cell(24, 6), 8.0))
	await _traverse(Vector2.RIGHT)
	assert_gt(_player.global_position.x, _cell(30.5, 6).x, "across the second gap")
	assert_true(await walk_to(_cell(35.6, 6), 8.0))
	await _traverse(Vector2.RIGHT)
	assert_almost_eq(_player.global_position, _cell(44, 6), Vector2.ONE * 24.0, "along the cable")
	assert_eq(_level(), ROOF)
	assert_true(await walk_to(_cell(48, 5.4), 8.0))
	Input.action_press(&"crouch")
	await _traverse(Vector2.RIGHT)
	Input.action_release(&"crouch")
	assert_eq(_level(), STREET, "down on the far side")
	var taken: float = float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second
	gut.p("Course: %.1f seconds, par %.1f" % [taken, PAR_SECONDS])
	assert_lt(taken, PAR_SECONDS)
	Events.player.flow_tier_changed.disconnect(note)
	assert_has(tiers, 2, "a clean run builds Flow")
	var health: HealthComponent = HealthComponent.of(_player)
	assert_eq(health.health, health.max_health, "nobody got hurt")
	assert_eq(
		_done,
		[&"climb", &"vault", &"jump", &"jump", &"zipline", &"drop", &"roll"] as Array[StringName]
	)


# --- One move at a time


func test_vault_over_the_fence_and_not_over_two() -> void:
	await _stand(10, 13, STREET)
	await _traverse(Vector2.DOWN)
	assert_eq(_done, [TraversalMove.VAULT] as Array[StringName])
	assert_gt(_player.global_position.y, _cell(10, 14.5).y)
	assert_ne(_player.collision_mask, 0, "walls count again")
	_tuning.override("vault.max_depth_m", 0.4)
	await _traverse(Vector2.UP)
	assert_eq(_refusals, [TraversalMove.TOO_THICK] as Array[StringName])
	assert_gt(_player.global_position.y, _cell(10, 14.5).y)


func test_no_vault_into_a_wall() -> void:
	await _stand(23, 5, ROOF)
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = Layers.bit(Layers.Category.SOLID, ROOF)
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(32, 96)
	wall.add_child(shape)
	wall.position = _cell(20, 5)
	sandbox.add_child(wall)
	await _traverse(Vector2.LEFT)
	assert_eq(_refusals, [TraversalMove.BLOCKED] as Array[StringName])
	assert_eq(_done.size(), 0)


func test_a_tired_player_still_vaults_but_slowly() -> void:
	await _stand(10, 13, STREET)
	Content.tuning(&"player").override("stamina.regen_per_second", 0.0)
	_stamina().value = 1.0
	bot.steer(Vector2.DOWN)
	await seconds(0.1)
	Input.action_press(&"traverse")
	await seconds(0.05)
	Input.action_release(&"traverse")
	assert_true(_traversal.is_moving())
	assert_gt(_traversal.current.seconds, _tuning.number("vault.min_seconds") * 1.5)
	assert_true(await _idle())


func test_jump_needs_stamina() -> void:
	await _stand(12, 6, ROOF)
	Content.tuning(&"player").override("stamina.regen_per_second", 0.0)
	_stamina().value = 5.0
	await _traverse(Vector2.RIGHT)
	assert_eq(_refusals, [TraversalMove.TIRED] as Array[StringName])
	assert_eq(_level(), ROOF)
	assert_lt(_player.global_position.x, _cell(13, 6).x)


func test_a_gap_that_is_too_wide_is_refused_until_the_long_jump() -> void:
	await _stand(37, 5, ROOF)
	await _traverse(Vector2.RIGHT)
	assert_eq(_refusals, [TraversalMove.TOO_WIDE] as Array[StringName])
	assert_lt(_player.global_position.x, _cell(38, 5).x, "still on the roof")
	_traversal.has_long_jump = true
	await _traverse(Vector2.RIGHT)
	assert_eq(_done, [TraversalMove.JUMP] as Array[StringName])
	assert_gt(_player.global_position.x, _cell(43, 5).x)


func test_a_slightly_crooked_jump_is_straightened() -> void:
	await _stand(12, 6, ROOF)
	await _traverse(Vector2.from_angle(deg_to_rad(20.0)))
	assert_eq(_done, [TraversalMove.JUMP] as Array[StringName])


func test_slide_keeps_the_pace_and_needs_room() -> void:
	await _stand(2, 12, STREET)
	Input.action_press(&"sprint")
	bot.steer(Vector2.RIGHT)
	await seconds(0.4)
	var from: float = _player.global_position.x
	await press(&"traverse")
	assert_true(await _idle())
	assert_eq(_done, [TraversalMove.SLIDE] as Array[StringName])
	assert_almost_eq(
		Units.to_metres(_player.global_position.x - from), _tuning.number("slide.distance_m"), 0.6
	)
	await _stand(1.8, 4, STREET)
	Input.action_press(&"sprint")
	bot.steer(Vector2.RIGHT)
	await seconds(0.05)
	await press(&"traverse")
	assert_true(await _idle())
	assert_eq(_done.size(), 1, "a wall leaves no room")


func test_climbing_is_interrupted_by_a_hard_hit() -> void:
	await _stand(3, 6, STREET)
	Input.action_press(&"traverse")
	await seconds(0.3)
	Input.action_release(&"traverse")
	assert_true(_traversal.is_moving())
	CombatBody.of(_player).stagger(0.3)
	await seconds(1.5)
	assert_eq(_level(), STREET)
	assert_true(_player.has_control())
	assert_eq(_done.size(), 0)
	assert_true(await bot.use(_link(&"pipe"), 5.0))
	assert_true(await bot.wait_until(func() -> bool: return _level() == ROOF, 3.0), "by hand")


func test_a_pipe_out_of_reach_is_not_climbed() -> void:
	await _stand(1, 6, STREET)
	await _traverse(Vector2.LEFT)
	assert_eq(_level(), STREET)
	assert_eq(_done.size(), 0)


func test_mantle_is_quick_and_needs_strength() -> void:
	await _stand(46, 9, STREET)
	Content.tuning(&"player").override("stamina.regen_per_second", 0.0)
	_stamina().value = 5.0
	await _traverse(Vector2.ZERO)
	assert_eq(_level(), STREET)
	assert_eq(_refusals, [TraversalMove.TIRED] as Array[StringName])
	_stamina().value = 100.0
	await _traverse(Vector2.ZERO)
	assert_eq(_level(), ROOF)
	assert_eq(_done, [TraversalMove.MANTLE] as Array[StringName])


func test_a_cable_only_goes_one_way() -> void:
	await _stand(44, 6, ROOF)
	await _traverse(Vector2.ZERO)
	assert_eq(_done.size(), 0)
	assert_almost_eq(_player.global_position, _cell(44, 6), Vector2.ONE * 4.0)


func test_a_drop_hurts_without_a_roll() -> void:
	await _stand(12, 6, ROOF)
	_player.rotation = 0.0
	Input.action_press(&"crouch")
	await _traverse(Vector2.ZERO)
	assert_eq(_level(), STREET)
	assert_eq(_done, [TraversalMove.DROP] as Array[StringName])
	var health: HealthComponent = HealthComponent.of(_player)
	var expected: float = _tuning.number("drop.damage") * RunMode.current().damage_taken()
	assert_almost_eq(health.max_health - health.health, expected, 0.001)


func test_no_drop_in_the_middle_of_a_roof() -> void:
	await _stand(5, 6, ROOF)
	Input.action_press(&"crouch")
	await _traverse(Vector2.UP)
	assert_eq(_level(), ROOF)
	assert_eq(_done.size(), 0)


func test_grapple_needs_the_line_the_range_and_open_sky() -> void:
	await _stand(15, 11, STREET)
	_player.rotation = -PI / 2.0
	await press(&"use_tool")
	assert_eq(_refusals, [TraversalMove.NO_LINE] as Array[StringName])
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	inventory.pick_up(ItemStack.create(&"item.grapple_line"))
	for grid: ItemGrid in [inventory.hotbar, inventory.backpack]:
		for index: int in grid.size():
			if grid.at(index) != null and grid.at(index).item_id == &"item.grapple_line":
				inventory.equip(grid, index)
	await press(&"use_tool")
	assert_eq(_refusals[-1], TraversalMove.NO_HOLD, "nothing but alley that way")
	assert_eq(_level(), STREET)
	await _stand(20, 12, STREET)
	_player.rotation = -PI / 2.0
	await press(&"use_tool")
	assert_true(await _idle())
	assert_eq(_done, [TraversalMove.GRAPPLE] as Array[StringName])
	assert_eq(_level(), ROOF)


func test_a_player_loaded_over_a_gap_is_put_on_a_roof() -> void:
	await _stand(14, 6, ROOF)
	await seconds(1.0)
	assert_true(_traversal.probe.can_stand(_player.global_position, ROOF), "on firm ground again")


func test_the_guide_shows_what_the_button_does() -> void:
	var guide: TraversalGuide = _traversal.get_node("Guide") as TraversalGuide
	await _stand(12, 6, ROOF)
	_player.rotation = 0.0
	await seconds(0.2)
	assert_eq(guide.shown.kind, TraversalMove.JUMP)
	await _stand(37, 5, ROOF)
	_player.rotation = 0.0
	await seconds(0.2)
	assert_eq(guide.shown.refusal, TraversalMove.TOO_WIDE)
	await _stand(5, 6, ROOF)
	await seconds(0.2)
	assert_null(guide.shown)


func _link(kind: StringName) -> TraversalLink:
	for node: Node in get_tree().get_nodes_in_group(TraversalLink.GROUP):
		var link: TraversalLink = node as TraversalLink
		if link.kind() == kind and LevelBody.level_of(link) == _level():
			return link
	return null
