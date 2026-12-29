class_name RegionArtSheet
extends Node2D
## Shows pictures side by side at world scale, in rows as wide as `row_m`, then rigs in some of
## their poses. For judging new art, and for the golden pictures.

const GAP: float = 12.0
## Animation, metres per second, and how far into it.
const POSES: Array[Array] = [
	["", 0.0, 0.0],
	["", 2.0, 0.3],
	["chase", 6.0, 0.4],
	["attack", 0.0, 0.33],
	["attack", 0.0, 0.52],
	["cry", 0.0, 0.5],
	["stagger", 0.0, 0.2],
	["dead", 0.0, 1.0],
]

@export var assets: Array[StringName] = []
@export var rigs: Array[PackedScene] = []
@export var row_m: float = 28.0


func _ready() -> void:
	var at: Vector2 = Vector2.ZERO
	var tallest: float = 0.0
	for id: StringName in assets:
		var picture: Sprite2D = Assets.sprite(id)
		var size: Vector2 = picture.texture.get_size() * picture.scale
		if at.x > 0.0 and at.x + size.x > Units.m(row_m):
			at = Vector2(0.0, at.y + tallest + GAP)
			tallest = 0.0
		picture.position = at + size / 2.0
		add_child(picture)
		at.x += size.x + GAP
		tallest = maxf(tallest, size.y)
	at = Vector2(0.0, at.y + tallest + GAP)
	for scene: PackedScene in rigs:
		for index: int in POSES.size():
			var rig: ArtRig = scene.instantiate() as ArtRig
			rig.position = at + Vector2(index + 0.5, 0.5) * Units.m(3.4)
			add_child(rig)
			_pose(rig, POSES[index])
		at.y += Units.m(3.4)


func _pose(rig: ArtRig, pose: Array) -> void:
	rig.set_process(false)
	var animation: StringName = StringName(pose[0] as String)
	if not rig.def.clips.has(animation):
		animation = &""
	var speed: float = Units.m(pose[1] as float)
	rig.velocity = Vector2.RIGHT * speed
	var loops: bool = animation != &"" and rig.def.clips[animation].loops()
	if loops:
		rig.set_stance(animation)
	for _frame: int in 60:
		rig.advance(1.0 / 60.0)
	if animation != &"" and not loops:
		rig.play(animation, 1.0)
	for _frame: int in roundi((pose[2] as float) * 60.0):
		rig.advance(1.0 / 60.0)
