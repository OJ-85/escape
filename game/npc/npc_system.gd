class_name NpcSystem
extends Node
## Keeps people where their schedules say: brings them into play with the part of the map they
## are on, sends them from place to place, and remembers who died. A world system.
##
## People come from `spawn npc=<id>` markers of a map, or from `add`.

const GROUP: StringName = &"npc_system"
const SPAWN: StringName = &"spawn"
const RADIO_SCENE: String = "res://game/npc/npc_radio_set.tscn"

var _residents: Dictionary[StringName, NpcResident] = {}
var _known_locations: Dictionary[int, bool] = {}
## Saved facts about people whose map has not been seen yet, by key.
var _saved: Dictionary[StringName, float] = {}
var _until_check: float = 0.0
var _tuning: TuningTable = Content.tuning(&"npc")


static func current(tree: SceneTree) -> NpcSystem:
	return tree.get_first_node_in_group(GROUP) as NpcSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var map: WorldMapEvents = Events.domain(&"world_map") as WorldMapEvents
	map.chunk_loaded.connect(_on_chunk_loaded)
	StoryEvents.bus().npc_died.connect(_on_npc_died)
	Services.save.register_section(&"npcs", save_state, load_state)


func _process(delta: float) -> void:
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = _tuning.number("check_seconds")
		update()


## Someone who lives at a spot. The key must be unique and stable, because it is saved.
func add(npc_id: StringName, home: StorySpot, key: StringName = npc_id) -> void:
	if _residents.has(key):
		return
	var resident: NpcResident = NpcResident.new()
	resident.key = key
	resident.def = Content.registry(&"npcs").get_def(npc_id) as NpcDef
	resident.home = home
	if resident.def == null:
		return
	_residents[key] = resident
	_apply_saved(resident)


## The person in play with this ID, or null.
func find(npc_id: StringName) -> Npc:
	for key: StringName in _residents:
		var resident: NpcResident = _residents[key]
		if resident.def.id == npc_id and resident.is_present():
			return resident.body
	return null


## False once someone with this ID has died. True for people nobody has met yet.
func is_alive(npc_id: StringName) -> bool:
	for key: StringName in _residents:
		if _residents[key].def.id == npc_id:
			return not _residents[key].is_dead
	return _saved.get(npc_id, 1.0) != 0.0


## Puts everyone where they belong. Happens by itself about twice a second.
func update() -> void:
	_read_locations()
	for key: StringName in _residents:
		_update_resident(_residents[key])


func save_state() -> Dictionary:
	var state: Dictionary = {}
	for key: StringName in _saved:
		state[String(key)] = _saved[key]
	for key: StringName in _residents:
		var resident: NpcResident = _residents[key]
		if resident.is_present() and not resident.is_dead:
			resident.health = HealthComponent.of(resident.body).health
		# Everyone in full health is as their definition says.
		if resident.is_dead:
			state[String(key)] = 0.0
		elif resident.health >= 0.0 and resident.health < resident.def.health:
			state[String(key)] = resident.health
		else:
			state.erase(String(key))
	return state


func load_state(state: Dictionary) -> void:
	_saved.clear()
	for key: String in state:
		_saved[StringName(key)] = state[key] as float
	for key: StringName in _residents:
		var resident: NpcResident = _residents[key]
		_remove(resident)
		resident.is_dead = false
		resident.health = -1.0
		resident.was_seen = false
		_apply_saved(resident)


func _apply_saved(resident: NpcResident) -> void:
	if _saved.has(resident.key):
		resident.health = _saved[resident.key]
		resident.is_dead = resident.health == 0.0
		_saved.erase(resident.key)


func _read_locations() -> void:
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		if _known_locations.has(node.get_instance_id()):
			continue
		_known_locations[node.get_instance_id()] = true
		for marker: MapMarker in (node as MapLocation).markers(SPAWN):
			if marker.props.has("npc"):
				var home: StorySpot = StorySpot.at(marker.global_position(), marker.level)
				add(StringName(marker.text("npc")), home, marker.save_id)


func _update_resident(resident: NpcResident) -> void:
	if resident.is_present():
		if not _is_loaded(resident.body.global_position, LevelBody.level_of(resident.body)):
			_remove(resident)
			return
	if resident.is_dead:
		return
	var spot: StorySpot = resident.wanted_spot(get_tree())
	if not resident.is_present():
		if spot != null and _is_loaded(spot.position, spot.level):
			if not resident.was_seen or _is_unseen(spot.position):
				_bring(resident, spot)
		return
	var here: Vector2 = resident.body.global_position
	if spot != null and spot.level == LevelBody.level_of(resident.body):
		resident.body.go_to(spot.position)
	elif _is_unseen(here):
		# Away, or on another level: they leave when nobody is looking.
		_remove(resident)


func _bring(resident: NpcResident, spot: StorySpot) -> void:
	var world: WorldRoot = WorldRoot.current(get_tree())
	var npc: Npc = Npc.create(resident.def.id)
	world.spawn(npc, spot.position, spot.level)
	npc.global_rotation = Rng.fixed(&"npc.facing", resident.key).randf() * TAU
	if resident.health >= 0.0:
		HealthComponent.of(npc).health = resident.health
	resident.body = npc
	resident.was_seen = true


func _remove(resident: NpcResident) -> void:
	if not resident.is_present():
		return
	if not resident.is_dead:
		resident.health = HealthComponent.of(resident.body).health
	resident.body.queue_free()
	resident.body = null


## Far enough from the player that nobody appears or vanishes in plain sight.
func _is_unseen(at: Vector2) -> bool:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		return true
	return player.global_position.distance_to(at) > Units.m(_tuning.number("unseen_m"))


## Whether there is ground under a point. Outside of maps, as in most sandboxes, there is.
func _is_loaded(at: Vector2, level: Layers.Level) -> bool:
	var is_on_map: bool = false
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if not location.bounds().has_point(at):
			continue
		for chunk: MapChunk in WorldStreamer.current(get_tree()).chunks():
			if chunk.location == location and chunk.is_built and chunk.part.level == level:
				if location.chunk_bounds(chunk.part.chunk).has_point(at):
					return true
		is_on_map = true
	return not is_on_map


func _on_npc_died(npc_id: StringName) -> void:
	for key: StringName in _residents:
		var resident: NpcResident = _residents[key]
		if resident.def.id == npc_id and resident.is_present():
			if HealthComponent.of(resident.body).is_dead():
				resident.is_dead = true


## `marker id=<place> radio=<npc>` is a radio set that reaches someone.
func _on_chunk_loaded(chunk: MapChunk) -> void:
	for marker: MapMarker in chunk.markers:
		if marker.type == StorySpot.MARKER and marker.props.has("radio"):
			var radio: NpcRadioSet = (load(RADIO_SCENE) as PackedScene).instantiate() as NpcRadioSet
			radio.npc_id = StringName(marker.text("radio"))
			(radio.get_node("LevelBody") as LevelBody).level = marker.level
			radio.position = marker.global_position() - chunk.global_position
			chunk.add_child(radio)
