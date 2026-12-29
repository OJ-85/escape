class_name CompanionWitness
extends Node
## Watches a companion for a test: whether they ever went by magic, and where they have been.

const TEO: StringName = &"npc.companions.teo"
const THOLE: StringName = &"npc.companions.thole"

## Steps longer than anybody can run or leap in one frame.
var jumps: int = 0
var moves: int = 0
var frames_by_level: Dictionary[Layers.Level, int] = {}
var furthest_m: float = 0.0

var _npc_id: StringName = &""
var _last: Vector2 = Vector2.INF
var _was_moving: bool = false


func _init(npc_id: StringName = TEO) -> void:
	_npc_id = npc_id


func _physics_process(_delta: float) -> void:
	var system: CompanionSystem = CompanionSystem.current(get_tree())
	var npc: Npc = system.find(_npc_id)
	if npc == null or not npc.is_inside_tree():
		return
	var at: Vector2 = npc.global_position
	if _last.is_finite() and at.distance_to(_last) > Units.m(0.8):
		jumps += 1
	_last = at
	var is_moving: bool = CompanionBrain.of(npc).is_moving()
	if is_moving and not _was_moving:
		moves += 1
	_was_moving = is_moving
	var level: Layers.Level = LevelBody.level_of(npc)
	frames_by_level[level] = frames_by_level.get(level, 0) + 1
	var player: Node2D = system.player_body()
	furthest_m = maxf(furthest_m, Units.to_metres(at.distance_to(player.global_position)))


func is_beside(within_m: float) -> bool:
	var system: CompanionSystem = CompanionSystem.current(get_tree())
	var npc: Npc = system.find(_npc_id)
	var player: Node2D = system.player_body()
	return (
		npc != null
		and npc.is_inside_tree()
		and not CompanionBrain.of(npc).is_moving()
		and LevelBody.level_of(npc) == LevelBody.level_of(player)
		and npc.global_position.distance_to(player.global_position) <= Units.m(within_m)
	)
