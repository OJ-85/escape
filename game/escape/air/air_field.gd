class_name AirField
extends Node
## The last step of the Air route in the world: the night at Tanner Field, and then the flight.
## A world system that does nothing until the finale quest gets there. See docs/features/air.md.

const GROUP: StringName = &"air_field"
const FINALE: StringName = &"quest.air.finale"
const LIGHTS: StringName = &"air.lights"
const PILOT: StringName = &"npc.air.pilot"
const SPEAKER: StringName = &"air.pilot.name"
const MUSIC: StringName = &"music.way_out"
const STREAM: StringName = &"air_field"
const STREET: Layers.Level = Layers.Level.STREET
const ENGINE_SKILL: Dictionary = {"if": "companion_skill", "skill": "repair"}
const REMARK_REST: float = 20.0

## The night, while it lasts. Null before and after.
var defence: AirDefence = null
var is_held: bool = false
var is_flown: bool = false
var flight: AirFlightLayer = null

var _stage: StringName = &""
var _waiting: Array[StringName] = []
var _until_orders: float = 0.0
var _until_remark: float = 0.0
var _tuning: TuningTable = Content.tuning(&"air")


static func current(tree: SceneTree) -> AirField:
	return tree.get_first_node_in_group(GROUP) as AirField


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(GROUP, save_state, load_state)
	Events.player.died.connect(_on_player_died)


func _physics_process(delta: float) -> void:
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests == null:
		return
	var stage: StringName = quests.stage_of(FINALE)
	if stage != _stage:
		_change_stage(stage)
	if _stage == &"hold":
		_hold(delta)
	elif _stage == &"fly" and flight == null and GameFlow.state == GameFlow.State.PLAYING:
		_take_off()
	var machine: AirHelicopter = helicopter()
	if machine != null:
		machine.spin = _spin()
		machine.is_whole = _stage in [&"dusk", &"hold", &"board", &"fly"]


# --- Asking


func helicopter() -> AirHelicopter:
	return get_tree().get_first_node_in_group(AirHelicopter.GROUP) as AirHelicopter


## Whether the floodlights burn.
func has_light() -> bool:
	if defence != null:
		return defence.has_power
	var quests: QuestLog = QuestLog.current(get_tree())
	return quests != null and quests.has_flag(LIGHTS) and _stage != &"fly"


func is_player_near() -> bool:
	var machine: AirHelicopter = helicopter()
	var player: Node2D = _player()
	if machine == null or player == null:
		return false
	var reach: float = Units.m(_tuning.number("defence.away_m"))
	return player.global_position.distance_to(machine.global_position) <= reach


# --- Doing


func restart_power() -> void:
	if defence != null and not defence.has_power:
		defence.restart_power()
		_say(&"air.say.light")


## Ends the night well at once. For debugging and tests.
func finish_night() -> void:
	is_held = true
	QuestLog.current(get_tree()).refresh()


func save_state() -> Dictionary:
	return {
		"held": is_held,
		"flown": is_flown,
		"night": defence.save_state() if defence != null else {},
		"waiting": _waiting.map(func(enemy: StringName) -> String: return String(enemy)),
	}


func load_state(state: Dictionary) -> void:
	is_held = state["held"] as bool
	is_flown = state["flown"] as bool
	var night: Dictionary = state["night"]
	_end_night()
	_stage = &""
	if not night.is_empty():
		_begin_night()
		defence.load_state(night)
		for enemy: String in state.get("waiting", []):
			_waiting.append(StringName(enemy))


# --- The night


func _change_stage(stage: StringName) -> void:
	_stage = stage
	if stage == &"hold" and defence == null:
		_begin_night()
		_say(&"air.say.start")
	elif stage != &"hold":
		_end_night()
	if stage == &"board":
		_hold_music({&"tension": 1.0, &"chase": 1.0})
	elif stage == &"" and not is_flown:
		_let_go_music()


func _begin_night() -> void:
	defence = AirDefence.new(Rng.stream(STREAM), RunMode.current().id)
	defence.power_failed.connect(_on_power_failed)
	defence.half_done.connect(_say.bind(&"air.say.half"))
	defence.spooling.connect(_on_spooling)
	defence.wave_due.connect(_on_wave_due)
	defence.ready_to_fly.connect(_on_ready_to_fly)
	defence.lost.connect(_lose.bind(&"air.toast.lost"))
	_hold_music({&"tension": 1.0})


func _end_night() -> void:
	defence = null
	_waiting.clear()
	var machine: AirHelicopter = helicopter()
	if machine != null:
		machine.expose(false)
		machine.patch_spot.enabled = false


func _hold(delta: float) -> void:
	var machine: AirHelicopter = helicopter()
	# Out of the player's reach the field is not loaded, and the night waits.
	if machine == null:
		return
	# Everything that is out tonight comes here, so the usual night has nobody left to send.
	var director: NightDirector = NightDirector.current(get_tree())
	if director != null and director.plan != null:
		director.end_night()
	machine.expose(true, _on_hull_hit)
	if not machine.patch_spot.interacted.is_connected(_on_patched):
		machine.patch_spot.interacted.connect(_on_patched)
		machine.patch_spot.hold_seconds = _tuning.number("defence.patch.seconds")
	machine.patch_spot.enabled = defence.can_patch()
	_until_remark -= delta
	defence.advance(delta, is_player_near(), StoryRules.all_met([ENGINE_SKILL]))
	if defence == null:
		return
	_send_waiting(machine)
	_until_orders -= delta
	if _until_orders <= 0.0:
		_until_orders = _tuning.number("defence.orders.every_s")
		_give_orders(machine)


## Whoever has nothing better to do walks up to the noise and the light.
func _give_orders(machine: AirHelicopter) -> void:
	var reach: float = Units.m(_tuning.number("defence.orders.reach_m"))
	for infected: Infected in _infected_near(machine, reach):
		if infected.state == Infected.State.IDLE:
			infected.behaviour.investigate(machine.global_position)


func _infected_near(machine: AirHelicopter, reach: float) -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or LevelBody.level_of(infected) != STREET:
			continue
		if infected.global_position.distance_to(machine.global_position) <= reach:
			result.append(infected)
	return result


## One in each frame, and only while there are not too many already.
func _send_waiting(machine: AirHelicopter) -> void:
	if _waiting.is_empty() or Engine.get_physics_frames() % 6 != 0:
		return
	var awake: int = 0
	for infected: Infected in _infected_near(machine, Units.m(60.0)):
		if infected.state != Infected.State.DORMANT and infected.state != Infected.State.DEAD:
			awake += 1
	if awake >= _tuning.integer("defence.wave.living_max"):
		return
	# Nobody can stand in the middle of the helicopter, so the ways are measured from beside it.
	var beside: Vector2 = machine.global_position + Vector2(0.0, Units.m(3.5))
	var at: Vector2 = NightEntry.new(machine).find(beside, Rng.stream(STREAM))
	if at == NightEntry.NOWHERE:
		return
	var enemy: StringName = _waiting.pop_front()
	var infected: Infected = InfectedSystem.current(get_tree()).spawn(enemy, at, STREET)
	if infected != null:
		infected.behaviour.investigate(machine.global_position)


func _on_wave_due(enemies: Array[StringName]) -> void:
	_waiting.append_array(enemies)


func _on_hull_hit(amount: float) -> void:
	if defence == null:
		return
	defence.damage(amount * _tuning.number("defence.hull_harm"))
	var machine: AirHelicopter = helicopter()
	Services.audio.play_at(&"sfx.combat.block", machine.global_position, STREET)
	if defence != null and defence.hull_share() < _tuning.number("defence.hurt_below"):
		if _until_remark <= 0.0:
			_until_remark = REMARK_REST
			_say(&"air.say.hurt")


func _on_patched(_actor: Node) -> void:
	if defence != null:
		defence.patch()
		Services.audio.play_at(&"sfx.hideout.hammer_1", helicopter().global_position, STREET)


func _on_power_failed() -> void:
	_say(&"air.say.dark")
	for node: Node in get_tree().get_nodes_in_group(AirGenerator.GROUP):
		var at: Vector2 = (node as Node2D).global_position
		Services.audio.play_at(&"sfx.hideout.generator_stop", at, STREET)
		Events.fx.effect_requested.emit(&"fx.sparks", at, STREET, {})


func _on_spooling() -> void:
	_say(&"air.say.spool")
	_hold_music({&"tension": 1.0, &"chase": 1.0})


func _on_ready_to_fly() -> void:
	_say(&"air.say.ready")
	finish_night()


## Back to the board. The parts stay packed, so the night can be tried again.
func _lose(toast: StringName) -> void:
	Events.ui.toast_requested.emit(toast, {})
	is_held = false
	_end_night()
	QuestLog.current(get_tree()).fail(FINALE)


func _on_player_died(_info: DamageInfo) -> void:
	if _stage in [&"hold", &"board"]:
		_lose(&"air.toast.died")


# --- The flight


func _take_off() -> void:
	is_held = true
	flight = AirFlightLayer.new()
	flight.is_helped = StoryRules.all_met([ENGINE_SKILL])
	flight.landed.connect(_on_landed)
	add_child(flight)
	_hold_music({&"tension": 1.0, &"chase": 1.0, &"siege": 1.0})


## The quest ends the run, and its picture stays black until the ending takes over.
func _on_landed() -> void:
	is_flown = true
	QuestLog.current(get_tree()).refresh()


# --- Small things


func _spin() -> float:
	if _stage == &"board" or _stage == &"fly":
		return 1.0
	return defence.spool_share() if defence != null else 0.0


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


func _say(text_key: StringName) -> void:
	Events.ui.subtitle_requested.emit(SPEAKER, text_key, NpcRadio.reading_seconds(text_key))


func _hold_music(layers: Dictionary[StringName, float]) -> void:
	var audio: AudioWorld = AudioWorld.current(get_tree())
	if audio != null:
		audio.hold_music(MUSIC, layers)


func _let_go_music() -> void:
	var audio: AudioWorld = AudioWorld.current(get_tree())
	if audio != null:
		audio.let_go_music()
