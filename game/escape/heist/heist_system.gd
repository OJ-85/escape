class_name HeistSystem
extends Node
## Runs the steps of the escape routes that answer back. One at a time: it begins where the
## player stands, sends its waves from out of sight, and is won once the player has got far
## enough away. Dying loses it, and the quest lets the player try again. A world system.

const GROUP: StringName = &"heist_system"
const SECTION: StringName = &"heists"
const RUNNING: StringName = &"running"
const WON: StringName = &"won"
const LOST: StringName = &"lost"
const TEXT_SECONDS: float = 5.0
const ENTRY_SECONDS: float = 0.5

## The one that runs, or null.
var running: HeistDef = null
## Those who are on their way, but have found no way in yet: `enemy` and `provoked` of each.
var waiting: Array[Dictionary] = []

var _results: Dictionary[StringName, StringName] = {}
var _place: Vector2 = Vector2.ZERO
var _seconds: float = 0.0
var _next_wave: int = 0
var _until_entry: float = 0.0


static func current(tree: SceneTree) -> HeistSystem:
	return tree.get_first_node_in_group(GROUP) as HeistSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)
	Events.player.died.connect(_on_player_died)


## `running`, `won`, `lost`, or empty before the first try.
func state_of(id: StringName) -> StringName:
	return RUNNING if running != null and running.id == id else _results.get(id, &"")


func begin(id: StringName) -> void:
	var def: HeistDef = HeistDef.find(id)
	var player: PlayerController = _player()
	if def == null or player == null:
		return
	running = def
	waiting.clear()
	_results.erase(id)
	_place = player.global_position
	_seconds = 0.0
	_next_wave = 0
	_make_noise()


## Ends it now, one way or the other.
func finish(result: StringName) -> void:
	if running != null:
		_results[running.id] = result
		running = null
		waiting.clear()


func _physics_process(delta: float) -> void:
	var player: PlayerController = _player()
	if player == null:
		return
	if not _carry in player.modifiers.speed:
		player.modifiers.speed.append(_carry)
	if running == null:
		return
	_seconds += delta
	while (
		_next_wave < running.waves.size()
		and _seconds >= (running.waves[_next_wave]["after_s"] as float)
	):
		_next_wave += 1
		_send(running.waves[_next_wave - 1])
	_until_entry -= delta
	if not waiting.is_empty() and _until_entry <= 0.0:
		_until_entry = ENTRY_SECONDS
		_let_in(player)
	var is_away: bool = player.global_position.distance_to(_place) >= Units.m(running.away_m)
	if is_away and _seconds >= running.least_seconds:
		finish(WON)


func _carry() -> float:
	return running.carry_speed if running != null else 1.0


func _send(wave: Dictionary) -> void:
	for _one: int in wave["count"] as int:
		waiting.append({"enemy": wave["enemy"], "provoked": wave.get("provoked", true)})
	_make_noise()
	_say(wave)


## Everybody who finds a way in now. Deep inside a building nobody does, and they wait outside.
func _let_in(player: PlayerController) -> void:
	var entry: NightEntry = NightEntry.new(player)
	var random: RandomNumberGenerator = Rng.stream(&"heists")
	for one: Dictionary in waiting.duplicate():
		var at: Vector2 = entry.find(player.global_position, random)
		if at == NightEntry.NOWHERE:
			return
		waiting.erase(one)
		var def: EnemyDef = Content.enemies.get_def(StringName(one["enemy"] as String)) as EnemyDef
		if def.has_tag(&"human"):
			_send_human(def, at, player, one["provoked"] as bool)
		else:
			_send_infected(def, at, player)


func _send_human(def: EnemyDef, at: Vector2, player: Node2D, is_provoked: bool) -> void:
	var system: HumanSystem = HumanSystem.current(get_tree())
	var unit: HumanUnit = system.spawn(def.id, at, Layers.Level.STREET)
	if is_provoked:
		unit.provoke()
	if system.is_against_player(unit):
		unit.warn(player, player.global_position)


func _send_infected(def: EnemyDef, at: Vector2, player: Node2D) -> void:
	var one: Infected = InfectedSystem.current(get_tree()).spawn(def.id, at, Layers.Level.STREET)
	one.behaviour.investigate(player.global_position)


func _say(wave: Dictionary) -> void:
	var text: StringName = StringName(wave.get("text_key", "") as String)
	if text == &"":
		return
	if running.speaker_key != &"":
		Events.ui.subtitle_requested.emit(running.speaker_key, text, TEXT_SECONDS)
	else:
		Events.ui.toast_requested.emit(text, {})


func _make_noise() -> void:
	if running.noise != &"":
		EncounterStage.noise_at(WorldRoot.current(get_tree()), running.noise, _place)


func _on_player_died(_info: DamageInfo) -> void:
	finish(LOST)


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as PlayerController


func save_state() -> Dictionary:
	var results: Dictionary = {}
	for id: StringName in _results:
		results[String(id)] = String(_results[id])
	return {
		"running": String(running.id) if running != null else "",
		"results": results,
		"place": [_place.x, _place.y],
		"seconds": _seconds,
		"next_wave": _next_wave,
		"waiting": waiting.duplicate(true),
	}


## Goes on where it was. Those who had come are saved by themselves.
func load_state(data: Dictionary) -> void:
	_results.clear()
	for id: String in data["results"]:
		_results[StringName(id)] = StringName(data["results"][id] as String)
	var id: String = data["running"]
	var is_known: bool = Content.registry(HeistDef.KIND).has(StringName(id))
	running = HeistDef.find(StringName(id)) if is_known else null
	var place: Array = data["place"]
	_place = Vector2(place[0] as float, place[1] as float)
	_seconds = data["seconds"]
	_next_wave = int(data["next_wave"] as float)
	waiting.assign(data["waiting"] as Array)
