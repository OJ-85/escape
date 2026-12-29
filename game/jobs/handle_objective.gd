class_name HandleObjective
extends QuestObjective
## Use something at a cell of a location. It is only there while the job needs it.

const HOLD_SECONDS: float = 1.0

var _spot: EncounterSpot = null


func end() -> void:
	if is_instance_valid(_spot):
		_spot.queue_free()


func refresh() -> void:
	if is_instance_valid(_spot) or count >= needed:
		return
	for node: Node in tree().get_nodes_in_group(MapLocation.GROUP):
		if (node as MapLocation).location_id == text("location"):
			_place(node as MapLocation)
			return


func _place(location: MapLocation) -> void:
	var cell: Vector2 = Vector2(data["column"] as float, data["row"] as float)
	_spot = (load(EncounterSpot.SCENE) as PackedScene).instantiate() as EncounterSpot
	_spot.prompt_key = text("use_key")
	_spot.hold_seconds = HOLD_SECONDS
	_spot.is_wanted = func() -> bool: return count < needed
	_spot.used.connect(add)
	SideSystem.put(_spot, location, Vector2i(cell), text("prop"))
