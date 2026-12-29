class_name WorldStreamer
extends Node
## Builds the chunks of every MapLocation near the player and removes those far away.
## Work is cut into steps and stops for the frame once the time budget is spent.

const GROUP: StringName = &"world_streamer"

## Milliseconds spent on building in the last frame, for the debug command and tests.
var last_build_ms: float = 0.0

## Chunks in the world by "location/level/x/y".
var _chunks: Dictionary[String, MapChunk] = {}
var _queue: Array[MapChunk] = []
var _until_check: float = 0.0
var _view_level: Layers.Level = Layers.Level.STREET
var _entered: MapLocation = null
var _tuning: TuningTable = Content.tuning(&"world")


static func current(tree: SceneTree) -> WorldStreamer:
	return tree.get_first_node_in_group(GROUP) as WorldStreamer


func _enter_tree() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		return
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = _tuning.number("stream.check_seconds")
		update_around(player.global_position)
		_note_location(player.global_position)
	_set_view_level(LevelBody.level_of(player))
	_build_within(_tuning.number("stream.budget_ms"))


## Starts loading what is near a point and drops what is far. The chunk under the point itself
## is finished at once, so nobody ever stands in the void after a jump.
func update_around(at: Vector2) -> void:
	var load_range: float = Units.m(_tuning.number("stream.load_radius_m"))
	var keep_range: float = maxf(load_range, Units.m(_tuning.number("stream.unload_radius_m")))
	_drop_far(at, keep_range)
	for location: MapLocation in _locations():
		if _distance(location.bounds(), at) > load_range:
			continue
		for chunk: Vector2i in location.chunks():
			if _distance(location.chunk_bounds(chunk), at) <= load_range:
				_enqueue(location, chunk)
	_queue.sort_custom(
		func(a: MapChunk, b: MapChunk) -> bool:
			return _chunk_distance(a, at) < _chunk_distance(b, at)
	)
	while not _queue.is_empty() and _chunk_distance(_queue[0], at) <= 0.0:
		_step()


## Loads everything around a point before returning. For loading screens and tests.
func load_now(at: Vector2) -> void:
	update_around(at)
	while not _queue.is_empty():
		_step()


func is_idle() -> bool:
	return _queue.is_empty()


## Finished and unfinished chunks.
func chunks() -> Array[MapChunk]:
	return _chunks.values()


func _enqueue(location: MapLocation, coordinates: Vector2i) -> void:
	var world: WorldRoot = WorldRoot.current(get_tree())
	for part: MapPart in location.parts_in(coordinates):
		var key: String = _key(location, part)
		if _chunks.has(key):
			continue
		var chunk: MapChunk = MapChunk.new(location, part)
		chunk.visible = _is_shown(part.level)
		world.level_container(part.level).add_child(chunk)
		_chunks[key] = chunk
		_queue.append(chunk)


func _build_within(budget_ms: float) -> void:
	var start: int = Time.get_ticks_usec()
	last_build_ms = 0.0
	while not _queue.is_empty() and last_build_ms < budget_ms:
		_step()
		last_build_ms = (Time.get_ticks_usec() - start) / 1000.0


func _step() -> void:
	var chunk: MapChunk = _queue[0]
	chunk.build_step()
	if chunk.is_built:
		_queue.pop_front()
		_events().chunk_loaded.emit(chunk)


func _drop_far(at: Vector2, keep_range: float) -> void:
	for key: String in _chunks.keys():
		var chunk: MapChunk = _chunks[key]
		var is_orphan: bool = not is_instance_valid(chunk.location)
		if not is_orphan and _chunk_distance(chunk, at) <= keep_range:
			continue
		if chunk.is_built:
			_events().chunk_unloading.emit(chunk)
		_queue.erase(chunk)
		_chunks.erase(key)
		chunk.queue_free()


func _note_location(at: Vector2) -> void:
	var here: MapLocation = null
	for location: MapLocation in _locations():
		if location.bounds().has_point(at):
			here = location
	if here != null and here != _entered:
		Events.world.location_entered.emit(here.location_id)
	_entered = here


func _set_view_level(level: Layers.Level) -> void:
	if level == _view_level:
		return
	_view_level = level
	for key: String in _chunks:
		_chunks[key].visible = _is_shown(_chunks[key].part.level)


## A roof would cover the street below it, and only from a roof can another level be seen.
func _is_shown(level: Layers.Level) -> bool:
	return (
		level == _view_level or (_view_level == Layers.Level.ROOF and level == Layers.Level.STREET)
	)


func _locations() -> Array[MapLocation]:
	var result: Array[MapLocation] = []
	result.assign(get_tree().get_nodes_in_group(MapLocation.GROUP))
	return result


func _key(location: MapLocation, part: MapPart) -> String:
	return "%d/%d/%d/%d" % [location.get_instance_id(), part.level, part.chunk.x, part.chunk.y]


func _chunk_distance(chunk: MapChunk, at: Vector2) -> float:
	return _distance(chunk.location.chunk_bounds(chunk.part.chunk), at)


static func _distance(area: Rect2, at: Vector2) -> float:
	return at.distance_to(at.clamp(area.position, area.end))


func _events() -> WorldMapEvents:
	return Events.domain(&"world_map") as WorldMapEvents
