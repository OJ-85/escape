class_name ArtWalker
extends Node2D
## Walks back and forth and acts at each end, to show a rig. Only for the sandbox.

@export var rig_scene: PackedScene = null
@export var speed_mps: float = 1.5
@export var distance_m: float = 6.0
@export var act: StringName = &""
@export var stance: StringName = &""
@export var held: StringName = &""
@export var pause_seconds: float = 1.2

var rig: ArtRig = null
var _start: Vector2 = Vector2.ZERO
var _way: float = 1.0
var _pause: float = 0.0


func _ready() -> void:
	_start = position
	rig = rig_scene.instantiate() as ArtRig
	add_child(rig)
	rig.set_stance(stance)
	rig.hold(&"hand_r", held)


func _physics_process(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		return
	position.x += Units.m(speed_mps) * _way * delta
	var gone: float = (position.x - _start.x) * _way
	if gone > (Units.m(distance_m) if _way > 0.0 else 0.0):
		_way = -_way
		_pause = pause_seconds
		if act != &"":
			rig.play(act)
	rotation = 0.0 if _way > 0.0 else PI
