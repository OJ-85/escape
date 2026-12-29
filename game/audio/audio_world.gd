class_name AudioWorld
extends Node
## One per world. Chooses background beds and music from what is going on.

const WIND: StringName = &"sfx.ambience.wind"
const NIGHT: StringName = &"sfx.ambience.night"
const DAWN: StringName = &"sfx.ambience.dawn"
const DAY: StringName = &"sfx.ambience.day"
const RAIN: StringName = &"sfx.ambience.rain"
const DEN: StringName = &"sfx.ambience.den"
const HEART: StringName = &"sfx.player.heartbeat_loop"
const INTERIOR: StringName = &"sfx.ambience.interior"
const SEWER: StringName = &"sfx.ambience.sewer"

var _tuning: TuningTable = Content.tuning(&"audio")
## By instance ID, because a hunter can be freed without a word.
var _hunters: Dictionary[int, bool] = {}
var _besieged: bool = false
var _uneasy_seconds: float = 0.0
var _until_check: float = 0.0


func _ready() -> void:
	Events.senses.player_noticed.connect(_on_noticed)
	Events.senses.player_lost.connect(_on_lost)
	Events.combat.entity_died.connect(_on_died)
	Events.hideout.siege_started.connect(_on_siege.bind(true))
	Events.hideout.siege_ended.connect(_on_siege.bind(false))
	_audio().set_music_suite(&"music.millrace")
	add_child(AudioCalls.new())


func _exit_tree() -> void:
	var audio: AudioSystem = _audio()
	audio.stop_world()
	# When the next world is already there, the music and beds are its business.
	if get_tree().get_nodes_in_group(Groups.WORLD_ROOT).size() > 1:
		return
	audio.ambience.silence()
	audio.set_music_suite(&"")
	for layer: StringName in AudioMusic.LAYERS:
		audio.set_music_layer(layer, 0.0)


func _physics_process(delta: float) -> void:
	_uneasy_seconds = maxf(_uneasy_seconds - delta, 0.0)
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = _tuning.number("ambience.check_seconds")
		_choose_beds()
		_choose_music()


## Whether anything is after the player.
func is_hunted() -> bool:
	for hunter: int in _hunters.keys():
		if not is_instance_id_valid(hunter):
			_hunters.erase(hunter)
	return not _hunters.is_empty()


func _choose_beds() -> void:
	var space: StringName = &""
	var ears: Node2D = _audio().listener()
	if ears != null:
		space = AudioPath.space_at(ears, ears.global_position, LevelBody.level_of(ears))
	var outside: float = 1.0 if space == &"" else _tuning.number("ambience.outside_heard_inside")
	if space == &"sewer" or space == &"mine":
		outside = 0.0
	var night: float = 1.0 if GameClock.is_night() else 0.0
	var beds: AudioAmbience = _audio().ambience
	beds.set_bed(WIND, outside * lerpf(1.0, _tuning.number("ambience.night_wind"), night))
	beds.set_bed(NIGHT, outside * night)
	beds.set_bed(DAWN, outside if GameClock.phase() == &"dawn" else 0.0)
	beds.set_bed(DAY, outside if GameClock.phase() == &"day" else 0.0)
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	beds.set_bed(RAIN, outside * lighting.rain if lighting != null else 0.0)
	beds.set_bed(INTERIOR, 1.0 if space == &"interior" else 0.0)
	var dens: DenSystem = DenSystem.current(get_tree())
	var in_den: bool = dens != null and dens.is_open()
	beds.set_bed(DEN, 1.0 if in_den else 0.0)
	beds.set_bed(SEWER, 1.0 if space == &"sewer" and not in_den else 0.0)
	beds.set_bed(HEART, _heart(ears))


## How loud the player's own heart is: only when little health is left.
func _heart(player: Node2D) -> float:
	var health: HealthComponent = HealthComponent.of(player) if player != null else null
	if health == null or health.is_dead():
		return 0.0
	var share: float = health.health / health.max_health
	return clampf(1.0 - share / _tuning.number("cues.heart_below"), 0.0, 1.0)


func _choose_music() -> void:
	var hunted: bool = is_hunted()
	if hunted:
		_uneasy_seconds = _tuning.number("music.uneasy_seconds")
	var calm: float = _tuning.number("music.explore.%s" % GameClock.phase())
	var unease: float = _tuning.number("music.tension.%s" % GameClock.phase())
	if _uneasy_seconds > 0.0:
		calm = 0.0
		unease = 1.0
	var audio: AudioSystem = _audio()
	audio.set_music_layer(&"explore", 0.0 if _besieged else calm)
	audio.set_music_layer(&"tension", unease)
	audio.set_music_layer(&"chase", 1.0 if hunted and not _besieged else 0.0)
	audio.set_music_layer(&"siege", 1.0 if _besieged else 0.0)


func _on_noticed(by: Node) -> void:
	# Once for each hunt, not for everyone who joins it.
	if not is_hunted() and _uneasy_seconds <= 0.0:
		Services.audio.play_ui(&"sfx.progress.noticed")
	_hunters[by.get_instance_id()] = true


func _on_lost(by: Node) -> void:
	_hunters.erase(by.get_instance_id())


func _on_died(entity: Node, _info: DamageInfo) -> void:
	_hunters.erase(entity.get_instance_id())


func _on_siege(_hideout_id: StringName, active: bool) -> void:
	_besieged = active


func _audio() -> AudioSystem:
	return Services.audio as AudioSystem
