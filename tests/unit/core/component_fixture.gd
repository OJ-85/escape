class_name ComponentFixture
extends RefCounted
## Builds small entities for component tests.


static func entity(level: Layers.Level = Layers.Level.STREET) -> Node2D:
	var root: Node2D = Node2D.new()
	root.add_to_group(Groups.ENTITY)
	var body: LevelBody = LevelBody.new()
	body.level = level
	root.add_child(body)
	return root


static func with_shape(area: Area2D, radius: float = 10.0) -> Area2D:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	area.add_child(shape)
	return area
