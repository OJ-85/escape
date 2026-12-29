extends Sandbox
## Every person side by side, one row each: standing, fighting, striking, staggered and dead.

const POSES: Array[StringName] = [&"", &"aim", &"attack_light", &"stagger", &"dead"]
const FRAMES: int = 14


func _ready() -> void:
	super()
	var row: int = 0
	for content: ContentDef in Content.enemies.with_tag(&"human"):
		var enemy: EnemyDef = content as EnemyDef
		if enemy.scene != "res://game/humans/human.tscn":
			continue
		for column: int in POSES.size():
			var rig: HumanRig = HumanRig.new()
			rig.rig_id = &"rig.player"
			rig.position = Vector2(46 + column * 72, 44 + row * 64)
			world.level_container(Layers.Level.STREET).add_child(rig)
			rig.dress(enemy, HumanTraits.of(enemy))
			rig.set_process(false)
			_pose(rig, POSES[column], HumanTraits.of(enemy).has_gun())
		row += 1


func _pose(rig: HumanRig, pose: StringName, has_gun: bool) -> void:
	if pose == &"aim":
		rig.set_stance(pose if has_gun else &"")
	elif pose != &"":
		rig.play(pose)
	# The dead need longer to lie down than a blow takes to land.
	for _frame: int in FRAMES * (5 if pose == &"dead" else 1):
		rig.advance(1.0 / 60.0)
