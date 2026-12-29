class_name SensesDummy
extends Node2D
## A creature that only stands there, to show who the player can see.


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_to_group(Groups.INFECTED)
	add_child(LevelBody.new())
	add_child(LightSensor.new())
	var body: Polygon2D = Polygon2D.new()
	body.color = Color(0.85, 0.84, 0.78)
	for corner: int in 8:
		body.polygon += PackedVector2Array([Vector2.from_angle(TAU * corner / 8.0) * 11.0])
	add_child(body)
