class_name HideoutSystem
extends Node
## One per world. Remembers every hideout, runs its generator and its Heat while the player is
## anywhere, puts barricades at its entrances, and makes ultraviolet light hurt the infected.

const GROUP: StringName = &"hideout_system"
const SECTION: StringName = &"hideouts"
const DIRECTOR: StringName = &"director"
const AVOIDS_UV: StringName = &"avoids_uv"

## Between siege_started and siege_ended.
var is_besieged: bool = false
## The hideout slept in last, and where its bed is. Empty before the first sleep.
var last_slept: StringName = &""
var last_bed: Vector2 = Vector2.ZERO

var _states: Dictionary[StringName, HideoutState] = {}
var _minutes: float = -1.0
var _until_burn: float = 0.0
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
	Events.player.respawned.connect(_on_respawned)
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


func _physics_process(delta: float) -> void:
	_until_burn -= delta
	if _until_burn <= 0.0:
		_until_burn = _tuning.number("uv.tick_seconds")
		_burn(_until_burn)


# --- Finding hideouts


## The state of a hideout, claimed or not. Made on first use.
func state_of(id: StringName) -> HideoutState:
	if not _states.has(id):
		_states[id] = HideoutState.new(id)
	return _states[id]


## Every hideout of the player, in all regions.
func claimed() -> Array[HideoutState]:
	var result: Array[HideoutState] = []
	for state: HideoutState in _states.values():
		if state.is_claimed:
			result.append(state)
	return result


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
	var director: NightDirector = NightDirector.current(get_tree())
	if is_besieged or director != null and director.is_attacking():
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


## The player lies down. This is where they wake after a death, even if the night cuts it short.
func note_bed(id: StringName, bed: Vector2) -> void:
	last_slept = id
	last_bed = bed
	var death: DeathSystem = DeathSystem.current(get_tree())
	if death != null:
		death.note_bed()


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
			var per_hour: float = -_tuning.number("heat.cooling_per_hour")
			per_hour += _tuning.number("heat.per_lamp_hour") * _lit_lamps(state)
			state.set_heat(state.heat + per_hour * minutes / 60.0)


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
		if node is MapLight:
			var lamp: HideoutCeilingLamp = HideoutCeilingLamp.create(
				node as MapLight, area, state.power
			)
			if lamp != null:
				node.add_child(lamp)
		if node is MapDoor or node is MapWindow:
			var thing: MapThing = node as MapThing
			if area.is_entrance(thing.marker):
				chunk.add_child(HideoutBarricade.create(thing, area))
	# Counted on the map, because a building can lie in several chunks.
	var lamps: int = area.location.markers(&"light").reduce(
		func(sum: int, marker: MapMarker) -> int: return sum + int(area.is_inside(marker)), 0
	)
	state.power.connect_load(&"ceiling", lamps * _tuning.number("ceiling_lamp_w"))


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


## A player who died at home would wake among those who got in, and die again dawn after dawn.
func _on_respawned(player: Node2D) -> void:
	var home: HideoutState = home_at(player.global_position, LevelBody.level_of(player))
	if home == null:
		return
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.state == Infected.State.DORMANT:
			continue
		if home.covers(infected.global_position, LevelBody.level_of(infected), 0.0):
			Services.save.mark_destroyed(infected.save_id())
			infected.queue_free()


func _lit_lamps(state: HideoutState) -> int:
	var lit: int = 0
	for node: Node in get_tree().get_nodes_in_group(HideoutFitting.GROUP):
		var lamp: HideoutLamp = node as HideoutLamp
		if lamp != null and lamp.hideout_id == state.id and state.power.feeds(lamp.load_id()):
			lit += 1
	return lit


# --- Ultraviolet light


func _burn(seconds: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		var sensor: LightSensor = LightSensor.of(node)
		if infected == null or infected.def == null or sensor == null:
			continue
		if sensor.uv < _tuning.number("uv.least"):
			continue
		var amount: float = _tuning.number("uv.damage_per_second") * sensor.uv * seconds
		HealthComponent.of(infected).apply_damage(DamageInfo.create(amount, DamageInfo.UV))
		# One held by a trap stays and burns.
		var is_free: bool = infected.state not in [Infected.State.DEAD, Infected.State.STAGGER]
		if is_free and not infected.def.has_tag(AVOIDS_UV):
			_drive_off(infected)


## It turns away from the light and has to notice its prey again.
func _drive_off(infected: Infected) -> void:
	var at: Vector2 = infected.global_position
	var away: Vector2 = Vector2.ZERO
	for node: Node in get_tree().get_nodes_in_group(Groups.LIGHT_SOURCE):
		var light: WorldLight = node as WorldLight
		if light != null and light.enabled and light.uv > 0.0:
			away += light.global_position.direction_to(at) * light.strength_at(at)
	if away.is_zero_approx():
		away = -Vector2.from_angle(infected.global_rotation)
	infected.behaviour.investigate(at + away.normalized() * Units.m(_tuning.number("uv.flee_m")))
	infected.perception.forget()
