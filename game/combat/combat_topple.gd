class_name CombatTopple
extends RefCounted
## Infected who are shoved fall over those behind them.


## `info` is the shove that hit `target`.
static func push_over(target: Node2D, info: DamageInfo) -> void:
	if target == null or not target.is_in_group(Groups.INFECTED):
		return
	var tuning: TuningTable = CombatDamage.tuning()
	var points: float = tuning.number("shove.topple_stagger")
	var down: float = tuning.number("shove.down")
	for node: Node in target.get_tree().get_nodes_in_group(Groups.INFECTED):
		if node != target and _is_behind(node as Node2D, target, info.direction):
			CombatBody.of(node).unbalance(points, down)


static func _is_behind(node: Node2D, target: Node2D, direction: Vector2) -> bool:
	var tuning: TuningTable = CombatDamage.tuning()
	var offset: Vector2 = node.global_position - target.global_position
	if offset.length() > Units.m(tuning.number("shove.topple_m")):
		return false
	if LevelBody.level_of(node) != LevelBody.level_of(target) or CombatBody.of(node) == null:
		return false
	return absf(direction.angle_to(offset)) <= deg_to_rad(tuning.number("shove.topple_degrees"))
