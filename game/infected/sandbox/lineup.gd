extends Sandbox
## The drawn placeholder of every type in every state, side by side, to judge how well they
## read. Types tagged `special` have rigs of their own, shown in `types_lineup`, and
## humans and boss fights are features of their own.

const LEFT_OUT: Array[StringName] = [&"special", &"human", &"boss_fight"]


func _ready() -> void:
	super()
	var row: int = 0
	for content: ContentDef in Content.enemies.all():
		if LEFT_OUT.any(content.has_tag):
			continue
		for state: int in Infected.State.size():
			var visual: InfectedVisual = InfectedVisual.new(content as EnemyDef)
			visual.position = Vector2(60 + state * 60, 50 + row * 70)
			world.level_container(Layers.Level.STREET).add_child(visual)
			visual.show_state(state as Infected.State)
		row += 1
