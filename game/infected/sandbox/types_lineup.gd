extends Sandbox
## The special types with their rigs, one row each: hiding or asleep, idle, chasing, attacking,
## staggered and dead, and in the middle of the special attack if it has a pose of its own.

const TAG: StringName = &"special"
const STATES: Array[Infected.State] = [
	Infected.State.DORMANT,
	Infected.State.IDLE,
	Infected.State.CHASE,
	Infected.State.ATTACK,
	Infected.State.STAGGER,
	Infected.State.DEAD,
]
const FRAMES: int = 24


func _ready() -> void:
	super()
	var row: int = 0
	for content: ContentDef in Content.enemies.with_tag(TAG):
		for column: int in STATES.size():
			var scene: PackedScene = load((content as EnemyDef).visual)
			var rig: ArtRig = scene.instantiate() as ArtRig
			rig.position = Vector2(50 + column * 84, 44 + row * 84)
			world.level_container(Layers.Level.STREET).add_child(rig)
			rig.set_process(false)
			rig.show_state(STATES[column])
			for _frame: int in FRAMES:
				rig.advance(1.0 / 60.0)
		_add_special(content as EnemyDef, row)
		row += 1


func _add_special(def: EnemyDef, row: int) -> void:
	var rig: ArtRig = (load(def.visual) as PackedScene).instantiate() as ArtRig
	rig.position = Vector2(50 + STATES.size() * 84, 44 + row * 84)
	world.level_container(Layers.Level.STREET).add_child(rig)
	rig.set_process(false)
	if not rig.has_animation(&"special"):
		rig.queue_free()
		return
	rig.swing(&"special", 0.4, 0.0)
	for _frame: int in FRAMES:
		rig.advance(1.0 / 60.0)
