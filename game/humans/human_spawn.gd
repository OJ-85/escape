class_name HumanSpawn
extends InfectedSpawn
## A `spawn` marker of a map. Humans go to HumanSystem and everybody else to InfectedSpawn.


func _ready() -> void:
	if not _is_human():
		super()
	elif _is_free():
		var unit: HumanUnit = HumanSystem.current(get_tree()).spawn(
			StringName(_marker.text("enemy")), global_position, _marker.level, _marker.save_id
		)
		unit.global_rotation = _random(&"facing") * TAU


func _exit_tree() -> void:
	if not _is_human():
		super()
		return
	var unit: HumanUnit = _find_unit()
	# One that is in a fight has left its place behind and stays in play.
	if unit != null and unit.is_calm():
		unit.queue_free()


func _is_human() -> bool:
	if not _marker.props.has("enemy"):
		return false
	var def: ContentDef = Content.enemies.get_def(StringName(_marker.text("enemy")))
	return def != null and def.has_tag(&"human")


func _is_free() -> bool:
	if Services.save.is_destroyed(_marker.save_id) or _find_unit() != null:
		return false
	return _random(&"spawn") < (_marker.props.get("chance", 1.0) as float)


func _find_unit() -> HumanUnit:
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		if (node as HumanUnit).saveable.save_id == _marker.save_id:
			return node as HumanUnit
	return null
