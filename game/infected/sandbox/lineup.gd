extends Sandbox
## Every type in every state, side by side, to judge how well they read.


func _ready() -> void:
	super()
	var row: int = 0
	for content: ContentDef in Content.enemies.all():
		for state: int in Infected.State.size():
			var visual: InfectedVisual = InfectedVisual.new(content as EnemyDef)
			visual.position = Vector2(60 + state * 60, 50 + row * 70)
			world.level_container(Layers.Level.STREET).add_child(visual)
			visual.show_state(state as Infected.State)
		row += 1
