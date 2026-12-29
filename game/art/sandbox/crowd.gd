class_name ArtCrowd
extends Node2D
## Many of one kind side by side, for judging whether a horde is made of different people.

const KINDS: Array[String] = ["husk", "husk", "husk", "sprinter", "sprinter"]
const COLUMNS: int = 12
const STEP: Vector2 = Vector2(38.0, 48.0)


func _ready() -> void:
	for row: int in KINDS.size():
		var scene: PackedScene = load("res://game/art/rig/%s_rig.tscn" % KINDS[row])
		for column: int in COLUMNS:
			var rig: ArtRig = scene.instantiate() as ArtRig
			rig.position = (Vector2(column, row) + Vector2(0.5, 0.5)) * STEP
			add_child(rig)
			rig.set_process(false)
			rig.advance(0.0)
