class_name HumanSpawn
extends InfectedSpawn
## A `spawn` marker of a map. Humans go to HumanSystem and everybody else to InfectedSpawn.
## With `unless=<flag>` the post is empty once the story flag is set.


func _ready() -> void:
	if not _is_human():
		super()
	elif _is_free():
		var unit: HumanUnit = HumanSystem.current(get_tree()).spawn(
			StringName(_marker.text("enemy")), global_position, _marker.level, _marker.save_id
		)
		unit.global_rotation = _random(&"facing") * TAU
		unit.route = _route()
		if unit is HumanMachine:
			(unit as HumanMachine).face_open()


func _exit_tree() -> void:
	if not _is_human():
		super()
		return
	var unit: HumanUnit = _find_unit()
	# One that is in a fight has left its place behind and stays in play.
	if unit != null and unit.is_calm():
		unit.queue_free()


## The markers `marker patrol=<word> step=<number>` of the same location whose first stop is
## nearest, if that is close. Without them it stays around its place.
func _route() -> PackedVector2Array:
	var stops: Dictionary[String, Array] = {}
	if _marker.location == null:
		return []
	for marker: MapMarker in _marker.location.markers(&"marker"):
		if marker.props.has("patrol") and marker.level == _marker.level:
			(stops.get_or_add(marker.text("patrol"), []) as Array).append(marker)
	var best: Array = []
	var least: float = Units.m(Content.tuning(&"humans").number("patrol_near_m"))
	for word: String in stops:
		var line: Array = stops[word]
		line.sort_custom(
			func(a: MapMarker, b: MapMarker) -> bool:
				return a.text("step").to_int() < b.text("step").to_int()
		)
		var gap: float = global_position.distance_to((line[0] as MapMarker).global_position())
		if gap <= least:
			least = gap
			best = line
	return PackedVector2Array(
		best.map(func(marker: MapMarker) -> Vector2: return marker.global_position())
	)


func _is_human() -> bool:
	if not _marker.props.has("enemy"):
		return false
	var def: ContentDef = Content.enemies.get_def(StringName(_marker.text("enemy")))
	return def != null and def.has_tag(&"human")


func _is_free() -> bool:
	if Services.save.is_destroyed(_marker.save_id) or _find_unit() != null:
		return false
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests != null and quests.has_flag(StringName(_marker.text("unless"))):
		return false
	return _random(&"spawn") < (_marker.props.get("chance", 1.0) as float)


func _find_unit() -> HumanUnit:
	for node: Node in get_tree().get_nodes_in_group(HumanSystem.UNITS):
		if (node as HumanUnit).saveable.save_id == _marker.save_id:
			return node as HumanUnit
	return null
