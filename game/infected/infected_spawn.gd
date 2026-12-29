class_name InfectedSpawn
extends Node2D
## A `spawn` marker of a map: puts its infected into the world when the chunk loads, and takes
## it out again with the chunk. Its state is kept in between, like that of everything saved.

var _marker: MapMarker = null


func map_setup(marker: MapMarker) -> void:
	_marker = marker


func _ready() -> void:
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	var stray: Infected = _find()
	if stray != null and system != null:
		system.strays.erase(stray.get_instance_id())
	# Characters are placed by the feature that owns them.
	if _marker.props.has("enemy") and _is_wanted():
		var infected: Infected = InfectedSystem.current(get_tree()).spawn(
			StringName(_marker.text("enemy")),
			global_position,
			_marker.level,
			_marker.save_id,
			_marker.text("state") == "dormant"
		)
		infected.global_rotation = _random(&"facing") * TAU


func _exit_tree() -> void:
	var infected: Infected = _find()
	if infected == null:
		return
	# One that is near the player has left its home behind and stays in play for now.
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	if infected.detail != InfectedSystem.Detail.FULL or system == null:
		infected.queue_free()
	else:
		system.strays[infected.get_instance_id()] = _marker


func _is_wanted() -> bool:
	if Services.save.is_destroyed(_marker.save_id) or _find() != null:
		return false
	# Decided by the seed, so it is the same each time the chunk loads.
	return _random(&"spawn") < (_marker.props.get("chance", 1.0) as float)


func _find() -> Infected:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and infected.save_id() == _marker.save_id:
			return infected
	return null


func _random(purpose: StringName) -> float:
	return Rng.fixed(purpose, _marker.save_id).randf()
