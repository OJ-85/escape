extends GutTest
## The flow field, on open ground with walls made by hand.

var _world: Node2D = null


func before_each() -> void:
	_world = add_child_autofree(Node2D.new()) as Node2D


## A wall one cell thick, in cells.
func _wall(cells: Rect2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = cells.size * Units.PER_METRE
	shape.shape = rectangle
	body.add_child(shape)
	body.position = cells.get_center() * Units.PER_METRE
	body.collision_layer = Layers.bit(Layers.Category.SOLID, Layers.Level.STREET)
	_world.add_child(body)


func _cell(x: int, y: int) -> Vector2:
	return (Vector2(x, y) + Vector2.ONE * 0.5) * Units.PER_METRE


func _field(from: Vector2, wish: Vector2) -> DriftField:
	await wait_physics_frames(2)
	var field: DriftField = DriftField.new(_world, from, wish, Layers.Level.STREET)
	while not field.is_ready:
		field.advance(1000)
	return field


func _walk(field: DriftField, from: Vector2) -> Vector2:
	var at: Vector2 = from
	for _step: int in 400:
		at += field.direction_at(at) * 8.0
	return at


func test_it_leads_around_a_wall() -> void:
	_wall(Rect2(5, -10, 1, 20))
	var field: DriftField = await _field(_cell(0, 0), _cell(10, 0))
	assert_gt(field.distance_at(_cell(0, 0)), 15, "longer than the straight line")
	assert_almost_eq(_walk(field, _cell(0, 0)), _cell(10, 0), Vector2.ONE * 32.0)
	assert_eq(field.distance_at(_cell(5, 0)), DriftField.NONE, "the wall itself has no way")


func test_a_closed_off_wish_leads_to_the_nearest_open_place() -> void:
	_wall(Rect2(8, -2, 5, 1))
	_wall(Rect2(8, 2, 5, 1))
	_wall(Rect2(8, -2, 1, 5))
	_wall(Rect2(12, -2, 1, 5))
	var field: DriftField = await _field(_cell(0, 0), _cell(10, 0))
	assert_lt(field.goal.distance_to(_cell(10, 0)), Units.m(4.0))
	assert_ne(field.goal, _cell(10, 0))
	assert_almost_eq(_walk(field, _cell(0, 0)), field.goal, Vector2.ONE * 32.0)


func test_nowhere_to_go_outside_the_field() -> void:
	var field: DriftField = await _field(_cell(0, 0), _cell(5, 0))
	assert_eq(field.direction_at(_cell(900, 0)), Vector2.ZERO)
	assert_eq(field.distance_at(_cell(900, 0)), DriftField.NONE)
