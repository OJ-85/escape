extends Sandbox
## A Drift of 60 at the west end of a street. It walks east, past the player.

const START: Vector2 = Vector2(-1100, -368)


func _ready() -> void:
	super()
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	for index: int in 60:
		@warning_ignore("integer_division")
		var place: Vector2 = Vector2(index % 12, index / 12 - 2) * Units.m(0.8)
		system.spawn(DriftHorde.DEF, START + place, Layers.Level.STREET)
