extends GutTest
## The sight cone, its limits, and the player's visibility score.

const STREET: Layers.Level = Layers.Level.STREET

var _world: WorldRoot = null
var _field: SightField = null


func before_each() -> void:
	_world = WorldRoot.new()
	add_child_autofree(_world)
	_field = SightField.new()


func _sees(metres: Vector2, exposure: float = 1.0, level: Layers.Level = STREET) -> bool:
	return _field.sees(_world, metres * Units.PER_METRE, level, exposure)


func _block(at: Vector2, category: Layers.Category) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = Layers.bit(category, STREET)
	body.position = at * Units.PER_METRE
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(32, 32)
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = rectangle
	body.add_child(shape)
	_world.add_child(body)


func test_the_cone_is_110_degrees_and_14_metres() -> void:
	assert_true(_sees(Vector2(13.9, 0)))
	assert_false(_sees(Vector2(14.1, 0)))
	assert_true(_sees(Vector2.from_angle(deg_to_rad(54)) * 5.0))
	assert_false(_sees(Vector2.from_angle(deg_to_rad(56)) * 5.0))
	assert_true(_sees(Vector2(-1.4, 0)), "close by, all around")
	assert_false(_sees(Vector2(-1.6, 0)))


func test_the_cone_turns_past_the_half_circle() -> void:
	_field.facing = deg_to_rad(175)
	assert_true(_sees(Vector2.from_angle(deg_to_rad(-140)) * 5.0))
	assert_false(_sees(Vector2(5, 0)))


func test_in_the_dark_only_near_things_are_seen() -> void:
	assert_false(_sees(Vector2(5, 0), 0.05))
	assert_true(_sees(Vector2(2.4, 0), 0.05))
	assert_true(_sees(Vector2(13, 0), 0.6), "a lit thing is seen from the dark")
	_field.night_vision = 1.0
	assert_true(_sees(Vector2(13, 0), 0.0))


func test_walls_and_veils_block_sight_but_low_things_do_not() -> void:
	_block(Vector2(4, 0), Layers.Category.SOLID)
	_block(Vector2(4, 3), Layers.Category.VEIL)
	_block(Vector2(4, -3), Layers.Category.LOW)
	await wait_physics_frames(2)
	assert_false(_sees(Vector2(8, 0)))
	assert_false(_sees(Vector2(8, 6)))
	assert_true(_sees(Vector2(8, -6)))


func test_height_levels() -> void:
	assert_false(_sees(Vector2(5, 0), 1.0, Layers.Level.ROOF))
	assert_false(_sees(Vector2(5, 0), 1.0, Layers.Level.BELOW))
	_field.level = Layers.Level.ROOF
	assert_true(_sees(Vector2(5, 0), 1.0, STREET), "a roof looks over the street")


func test_drawn_rays_agree_with_the_rule() -> void:
	_block(Vector2(5, 0), Layers.Category.SOLID)
	await wait_physics_frames(2)
	_field.cast(_world)
	var middle: float = _field.cone_rays[floori(_field.cone_rays.size() / 2.0)]
	assert_almost_eq(middle, Units.m(4.5), 0.5, "the ray stops at the wall")
	assert_almost_eq(_field.cone_rays[0], Units.m(14), 0.01)
	assert_true(_sees(Vector2(4.4, 0)))
	assert_false(_sees(Vector2(5.6, 0)))


func test_visibility_rises_with_light_and_movement() -> void:
	assert_almost_eq(SensesSystem.score(1.0, 4.5), 1.0, 0.001)
	assert_almost_eq(SensesSystem.score(1.0, 0.0), 0.7, 0.001)
	assert_almost_eq(SensesSystem.score(0.0, 0.0), 0.07, 0.001)
	assert_almost_eq(SensesSystem.score(1.0, 4.5, 0.5), 0.5, 0.001)
	assert_eq(SensesSystem.score(1.0, 20.0, 3.0), 1.0, "never above 1")
