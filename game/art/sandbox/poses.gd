class_name ArtPoses
extends Node2D
## A sheet of still poses: one row per rig, one column per moment. For judging animation.

const RIGS: Array[String] = ["player", "husk", "sprinter"]
const STEP: Vector2 = Vector2(48.0, 58.0)
## Animation, speed in metres per second, and how far into it. Missing ones are left out.
const MOMENTS: Array[Array] = [
	["", 0.0, 0.0],
	["", 1.3, 0.1],
	["", 1.3, 0.3],
	["", 6.2, 0.1],
	["", 6.2, 0.3],
	["aim", 0.0, 0.0],
	["block", 0.0, 0.0],
	["attack_light", 0.0, 0.24],
	["attack_light", 0.0, 0.46],
	["attack_heavy", 0.0, 0.38],
	["shove", 0.0, 0.42],
	["sleep", 0.0, 0.0],
	["search", 0.0, 0.35],
	["chase", 2.4, 0.2],
	["attack", 0.0, 0.33],
	["attack", 0.0, 0.52],
	["stagger", 0.0, 0.2],
	["dead", 0.0, 1.0],
]

## Leave the first row wide enough for the original fall.
const EXTRA: Array[Array] = [
	["sleep", 0.0, 0.0],
	["search", 0.0, 0.35],
	["dead_back", 0.0, 1.0],
]
## The player's other swings, in a row of their own.
const SWINGS: Array[Array] = [
	["stab", 0.0, 0.42],
	["thrust", 0.0, 0.44],
	["lunge", 0.0, 0.36],
	["lunge", 0.0, 0.5],
	["overhead", 0.0, 0.36],
	["overhead", 0.0, 0.5],
	["backhand", 0.0, 0.28],
	["backhand", 0.0, 0.48],
]


func _ready() -> void:
	for row: int in RIGS.size():
		_show_row(row, RIGS[row], MOMENTS)
	_show_row(RIGS.size(), "player", SWINGS + EXTRA)


func _show_row(row: int, kind: String, moments: Array[Array]) -> void:
	var column: int = 0
	var scene: PackedScene = load("res://game/art/rig/%s_rig.tscn" % kind)
	for moment: Array in moments:
		if row == 0 and EXTRA.has(moment):
			continue
		var rig: ArtRig = scene.instantiate() as ArtRig
		rig.position = Vector2(column + 0.5, row + 0.5) * STEP
		add_child(rig)
		var animation: StringName = StringName(moment[0] as String)
		if animation != &"" and not rig.def.clips.has(animation):
			rig.queue_free()
			continue
		_pose(rig, animation, moment[1] as float, moment[2] as float)
		column += 1


func _pose(rig: ArtRig, animation: StringName, speed_mps: float, share: float) -> void:
	rig.set_process(false)
	if rig.rig_id == &"rig.player" and animation not in [&"sleep", &"search", &"dead_back"]:
		rig.hold(&"hand_r", &"sprite.weapons.pipe")
	rig.velocity = Vector2.RIGHT * Units.m(speed_mps)
	if animation != &"" and rig.def.clips[animation].loops():
		rig.set_stance(animation)
	for _frame: int in 60:
		rig.advance(1.0 / 60.0)
	if speed_mps > 0.0:
		var stride: float = Units.m(1.5 if speed_mps < 3.0 else 2.7)
		rig.advance(share * stride / Units.m(speed_mps))
	if animation != &"" and not rig.def.clips[animation].loops():
		rig.play(animation, 1.0)
		for _frame: int in roundi(share * 60.0):
			rig.advance(1.0 / 60.0)
