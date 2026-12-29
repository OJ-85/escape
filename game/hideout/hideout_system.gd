class_name HideoutSystem
extends Node
## One per world. Remembers every hideout, runs its generator and its Heat while the player is
## anywhere, and puts barricades at its entrances.

const GROUP: StringName = &"hideout_system"
const SECTION: StringName = &"hideouts"
const DIRECTOR: StringName = &"director"

## Between siege_started and siege_ended.
var is_besieged: bool = false
## The hideout slept in last, and where its bed is. Empty before the first sleep.
var last_slept: StringName = &""
var last_bed: Vector2 = Vector2.ZERO

var _states: Dictionary[StringName, HideoutState] = {}
var _minutes: float = -1.0
var _tuning: TuningTable = Content.tuning(&"hideout")


static func current(tree: SceneTree) -> HideoutSystem:
	return tree.get_first_node_in_group(GROUP) as HideoutSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	(Events.domain(&"world_map") as WorldMapEvents).chunk_loaded.connect(_on_chunk_loaded)
	Events.senses.noise_emitted.connect(_on_noise)
	Events.combat.entity_died.connect(_on_died)
	Events.world.phase_changed.connect(_on_phase_changed)
	Events.hideout.siege_started.connect(_on_siege.bind(true))
	Events.hideout.siege_ended.connect(_on_siege.bind(false))
	# The night director may not be part of this build.
	if Extensions.pick(&"event_domains", DIRECTOR) != null:
		Events.domain(DIRECTOR).connect(&"power_cut", cut_power)
	Services.save.register_section(SECTION, save_state, load_state)


func _process(_delta: float) -> void:
	var now: float = GameClock.total_minutes()
	# The clock also jumps back, when a save is loaded.
	if _minutes >= 0.0 and now > _minutes:
		advance(now - _minutes)
	_minutes = now


# --- Finding hideouts


## The state of a hideout, claimed or not. Made on first use.
func state_of(id: StringName) -> HideoutState:
	if not _states.has(id):
		_states[id] = HideoutState.new(id)
	return _states[id]


## The claimed hideout at a place, or within a distance of it, or null.
func home_at(point: Vector2, level: Layers.Level, margin_m: float = 0.0) -> HideoutState:
	for state: HideoutState in _states.values():
		if state.covers(point, level, margin_m):
			return state
	return null


## Doors and windows of a hideout near the player, each with a place for a barricade.
func barricades(id: StringName) -> Array[HideoutBarricade]:
	var result: Array[HideoutBarricade] = []
	for node: Node in get_tree().get_nodes_in_group(HideoutBarricade.GROUP):
		if (node as HideoutBarricade).hideout_id == id:
			result.append(node as HideoutBarricade)
	return result


# --- Rest


## Why nobody can sleep here now, as a text key, or empty when it is quiet.
func rest_problem(at: Vector2, level: Layers.Level) -> StringName:
	if is_besieged:
		return &"hideout.bed.siege"
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.state == Infected.State.DORMANT:
			continue
		var metres: float = Units.to_metres(infected.global_position.distance_to(at))
		var hunts: bool = infected.state in [Infected.State.CHASE, Infected.State.ATTACK]
		if hunts and metres <= _tuning.number("sleep.hunted_m"):
			return &"hideout.bed.hunted"
		if metres <= _tuning.number("sleep.near_m") and LevelBody.level_of(infected) == level:
			return &"hideout.bed.too_near"
	return &""


func note_sleep(id: StringName, bed: Vector2, hours: float) -> void:
	last_slept = id
	last_bed = bed
	Events.hideout.slept.emit(id, hours)


# --- Time, Heat and power


## Moves every hideout forward, in in-game minutes.
func advance(minutes: float) -> void:
	for state: HideoutState in _states.values():
		state.power.advance(minutes)
		if state.is_claimed and not GameClock.is_night():
			var cooled: float = _tuning.number("heat.cooling_per_hour") * minutes / 60.0
			state.set_heat(state.heat - cooled)


## Stops the generators around a place, for in-game events such as a power cut.
func cut_power(at: Vector2, radius_m: float, seconds: float) -> void:
	for state: HideoutState in _states.values():
		if state.is_claimed and state.bounds.grow(Units.m(radius_m)).has_point(at):
			state.power.cut(seconds * Content.tuning(&"clock").number("minutes_per_second"))


func save_state() -> Dictionary:
	var hideouts: Dictionary = {}
	for id: StringName in _states:
		hideouts[String(id)] = _states[id].save_state()
	return {
		"hideouts": hideouts,
		"last_slept": String(last_slept),
		"last_bed": [last_bed.x, last_bed.y],
	}


## Keeps the state objects that exist, because things in the world hold on to them.
func load_state(data: Dictionary) -> void:
	_minutes = -1.0
	last_slept = StringName(data["last_slept"] as String)
	var bed: Array = data["last_bed"]
	last_bed = Vector2(bed[0] as float, bed[1] as float)
	var hideouts: Dictionary = data["hideouts"]
	for id: StringName in _states.keys():
		if not hideouts.has(String(id)):
			_states[id].load_state(HideoutState.new(id).save_state())
	for id: String in hideouts:
		state_of(StringName(id)).load_state(hideouts[id] as Dictionary)


func _on_chunk_loaded(chunk: MapChunk) -> void:
	var area: HideoutArea = HideoutArea.in_location(chunk.location)
	if area == null:
		return
	var state: HideoutState = state_of(area.id)
	if state.is_claimed:
		state.locate(area)
	for node: Node in chunk.get_children():
		if node is MapDoor or node is MapWindow:
			var thing: MapThing = node as MapThing
			if area.is_entrance(thing.marker):
				chunk.add_child(HideoutBarricade.create(thing, area))


func _on_noise(noise: NoiseEvent) -> void:
	if noise.team != Groups.INFECTED:
		_heat_up(noise.position, noise.level, HideoutState.heat_of_noise(noise.radius_m))


func _on_died(entity: Node, _info: DamageInfo) -> void:
	# Doors and barricades die too.
	if entity is CharacterBody2D and not entity.is_in_group(Groups.PLAYER):
		var at: Vector2 = (entity as Node2D).global_position
		_heat_up(at, LevelBody.level_of(entity), _tuning.number("heat.per_kill"))


## The night itself adds nothing: by then the size of the siege has been decided.
func _heat_up(at: Vector2, level: Layers.Level, amount: float) -> void:
	if amount <= 0.0 or GameClock.is_night():
		return
	var home: HideoutState = home_at(at, level, _tuning.number("heat.radius_m"))
	if home != null:
		home.set_heat(home.heat + amount)


func _on_phase_changed(_from: StringName, to: StringName) -> void:
	if to == GameClock.DAWN:
		for state: HideoutState in _states.values():
			state.set_heat(state.heat * _tuning.number("heat.left_after_night"))


func _on_siege(_id: StringName, active: bool) -> void:
	is_besieged = active
