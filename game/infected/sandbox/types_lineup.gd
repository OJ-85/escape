extends Sandbox
## The special types with their rigs, one row each: hiding or asleep, idle, chasing, attacking,
## staggered and dead.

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
		row += 1
