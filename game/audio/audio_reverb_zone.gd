class_name AudioReverbZone
extends Area2D
## A room with its own echo. Follows the height level of the entity it is in.

@export_enum("interior", "sewer", "mine") var space: String = "interior"
## Makes a rectangle around the node. Leave it at zero to add your own collision shape.
@export var size: Vector2 = Vector2.ZERO


func _ready() -> void:
	monitoring = false
	collision_mask = 0
	if size != Vector2.ZERO:
		var rectangle: RectangleShape2D = RectangleShape2D.new()
		rectangle.size = size
		var shape: CollisionShape2D = CollisionShape2D.new()
		shape.shape = rectangle
		add_child(shape)
	LevelBody.follow(self, _apply_level)


func _apply_level(level: Layers.Level) -> void:
	collision_layer = Layers.bit(Layers.Category.ZONE, level)
