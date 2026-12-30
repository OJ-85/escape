class_name AudioSystem
extends AudioService
## Plays every sound the player hears. Registered as the service `audio`.
## See docs/features/audio.md.

const SETTING_PREFIX: String = "setting.audio."
const VOLUME_BUSES: Array[StringName] = [&"Master", &"Music", &"Sfx", &"Ambience", &"Ui", &"Voice"]
const EXIT_MIXES: int = 3
const EXIT_LIMIT_MSEC: int = 600
const DIRECT_BUSES: Dictionary[StringName, StringName] = {
	&"ambience": &"Ambience", &"ui": &"Ui", &"voice": &"Voice"
}

var music: AudioMusic = AudioMusic.new()
var ambience: AudioAmbience = AudioAmbience.new()

var _tuning: TuningTable = Content.tuning(&"audio")
var _voices: Dictionary[int, AudioVoice] = {}
var _last_voice: int = NO_VOICE
var _idle_players: Array[AudioStreamPlayer2D] = []
var _ui_players: Array[AudioStreamPlayer] = []
var _next_ui: int = 0
## Sounds in the world stop with the game when it is paused. Music and the interface go on.
var _world_host: Node = Node.new()
var _ears: AudioListener2D = AudioListener2D.new()
var _until_check: float = 0.0
var _streams: Dictionary[StringName, AudioStream] = {}
var _defaults: Dictionary[StringName, AudioSoundDef] = {}
var _last_variant: Dictionary[StringName, StringName] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world_host.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world_host)
	add_child(AudioMixLock.new(AudioMixLock.TAKE))
	add_child(AudioMixLock.new(AudioMixLock.RETURN))
	add_child(_ears)
	music.name = "Music"
	add_child(music)
	AudioLateMusic.begin(music)
	ambience.name = "Ambience"
	add_child(ambience)
	add_child(AudioCues.new())
	for _index: int in _tuning.integer("voices.ui"):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"Ui"
		add_child(player)
		_ui_players.append(player)
	for bus: StringName in VOLUME_BUSES:
		_apply_setting(StringName(SETTING_PREFIX + String(bus).to_lower()))
	Events.app.setting_changed.connect(
		func(id: StringName, _value: Variant) -> void: _apply_setting(id)
	)


## The engine reports sounds that still play when the game closes as leaks. The audio thread
## lets go of them a few mixes later.
func _exit_tree() -> void:
	for player: Node in find_children("*", "AudioStreamPlayer", true, false):
		(player as AudioStreamPlayer).stop()
	stop_world()
	var give_up: int = Time.get_ticks_msec() + EXIT_LIMIT_MSEC
	var mixes: int = 0
	var before: float = AudioServer.get_time_since_last_mix()
	while mixes < EXIT_MIXES and Time.get_ticks_msec() < give_up:
		OS.delay_msec(2)
		var now: float = AudioServer.get_time_since_last_mix()
		mixes += int(now < before)
		before = now


func _physics_process(delta: float) -> void:
	var player: Node2D = listener()
	if player != null:
		_ears.global_position = player.global_position
		if not _ears.is_current():
			_ears.make_current()
	elif _ears.is_current():
		_ears.clear_current()
	_until_check -= delta
	var check: bool = _until_check <= 0.0
	if check:
		_until_check = _tuning.number("occlusion.check_seconds")
	for voice: AudioVoice in _voices.values():
		_update(voice, delta, check)


# --- The contract


func play_at(id: StringName, at: Vector2, level: Layers.Level) -> int:
	var voice: AudioVoice = _start(id, at, level)
	return voice.id if voice != null else NO_VOICE


func play_on(id: StringName, node: Node2D) -> int:
	var voice: AudioVoice = _start(id, node.global_position, LevelBody.level_of(node))
	if voice == null:
		return NO_VOICE
	voice.node = node
	voice.follows = true
	return voice.id


func play_ui(id: StringName) -> void:
	var def: AudioSoundDef = def_of(id)
	(Events.domain(&"audio") as AudioEvents).direct_sound_played.emit(def)
	var stream: AudioStream = _pick_stream(def)
	if stream == null:
		return
	var player: AudioStreamPlayer = _ui_players[_next_ui]
	_next_ui = (_next_ui + 1) % _ui_players.size()
	player.stream = stream
	player.bus = DIRECT_BUSES.get(def.bus, &"Ui")
	player.volume_db = def.volume_db  # unlocked: the old sound is gone
	player.pitch_scale = _pitch(def)
	player.play()
	music.duck.hear(def, stream.get_length())


func set_volume(voice: int, volume: float) -> void:
	if _voices.has(voice):
		_voices[voice].volume = clampf(volume, 0.0, 1.0)
		_voices[voice].apply_volume()


func stop(voice: int, fade_seconds: float = 0.0) -> void:
	if _voices.has(voice):
		# Cutting a sound off in the middle clicks, so there is always a short fade.
		_voices[voice].fade_rate = 1.0 / maxf(fade_seconds, _tuning.number("voices.stop_seconds"))


func set_music_suite(suite_id: StringName) -> void:
	music.set_suite(suite_id)


func set_music_layer(layer: StringName, intensity: float) -> void:
	music.set_layer(layer, intensity)


# --- For this feature, its tests and debug tools


## The playing voices by handle. Read only.
func voices() -> Dictionary[int, AudioVoice]:
	return _voices


## Ends every sound of a world that is going away.
func stop_world() -> void:
	for voice: AudioVoice in _voices.values():
		_release(voice)


func listener() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


func def_of(id: StringName) -> AudioSoundDef:
	var registry: ContentRegistry = Content.registry(&"sounds")
	if registry.has(id):
		return registry.get_def(id) as AudioSoundDef
	if not _defaults.has(id):
		_defaults[id] = AudioSoundDef.new()
		_defaults[id].id = id
	return _defaults[id]


static func is_loop(stream: AudioStream) -> bool:
	if stream is AudioStreamWAV:
		return (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	return stream is AudioStreamOggVorbis and (stream as AudioStreamOggVorbis).loop


# --- Voices


func _start(id: StringName, at: Vector2, level: Layers.Level) -> AudioVoice:
	var def: AudioSoundDef = def_of(id)
	(Events.domain(&"audio") as AudioEvents).world_sound_played.emit(def, at, level)
	var stream: AudioStream = _pick_stream(def)
	if stream == null:
		return null
	# A loop may start far away, because the player can walk up to it.
	var loops: bool = is_loop(stream)
	var ears: Node2D = listener()
	if not loops and ears != null and _distance(at) > Units.m(def.reach_m):
		return null
	if not _make_room(def, at):
		return null
	var voice: AudioVoice = AudioVoice.new()
	_last_voice += 1
	voice.id = _last_voice
	voice.def = def
	voice.level = level
	voice.loops = loops
	voice.player = _take_player()
	voice.player.stream = stream
	voice.player.pitch_scale = _pitch(def)
	voice.player.max_distance = Units.m(def.reach_m)
	voice.player.attenuation = _tuning.number("voices.attenuation")
	voice.player.global_position = at
	_route(voice)
	voice.loss_db = voice.loss_target
	voice.apply_volume()
	voice.player.finished.connect(_release.bind(voice), CONNECT_ONE_SHOT)
	_voices[voice.id] = voice
	voice.player.play()
	music.duck.hear(def, stream.get_length(), _distance(at) / Units.m(def.reach_m))
	return voice


func _update(voice: AudioVoice, delta: float, check: bool) -> void:
	if voice.is_lost():
		# The node is gone, but the sound still needs a moment to end without a click.
		voice.follows = false
		stop(voice.id)
	elif voice.follows:
		voice.player.global_position = voice.node.global_position
		voice.level = LevelBody.level_of(voice.node)
	if check:
		_route(voice)
	voice.loss_db = move_toward(
		voice.loss_db, voice.loss_target, _tuning.number("occlusion.db_per_second") * delta
	)
	voice.fade -= voice.fade_rate * delta
	if voice.fade <= 0.0:
		_release(voice)
	else:
		voice.apply_volume()


func _route(voice: AudioVoice) -> void:
	if DIRECT_BUSES.has(voice.def.bus):
		voice.player.bus = DIRECT_BUSES[voice.def.bus]
		return
	var world: WorldRoot = WorldRoot.current(get_tree())
	var ears: Node2D = listener()
	if world == null or ears == null:
		voice.player.bus = AudioPath.CLEAR_BUS
		return
	var path: AudioPath = AudioPath.find(
		world,
		voice.player.global_position,
		voice.level,
		ears.global_position,
		LevelBody.level_of(ears)
	)
	voice.player.bus = path.bus
	voice.loss_target = path.loss_db


## Frees a voice when too many are playing. False when the new sound matters least.
func _make_room(def: AudioSoundDef, at: Vector2) -> bool:
	var same: Array[AudioVoice] = []
	var furthest: AudioVoice = null
	for voice: AudioVoice in _voices.values():
		if voice.def == def:
			same.append(voice)
		if voice.loops:
			continue
		if furthest == null or _voice_distance(voice) > _voice_distance(furthest):
			furthest = voice
	if same.size() >= _tuning.integer("voices.same_sound"):
		# Voices are in the order in which they started.
		_release(same[0])
		return true
	if _voices.size() < _tuning.integer("voices.world"):
		return true
	if furthest == null or _voice_distance(furthest) < _distance(at):
		return false
	_release(furthest)
	return true


func _voice_distance(voice: AudioVoice) -> float:
	return _distance(voice.player.global_position)


func _distance(at: Vector2) -> float:
	var ears: Node2D = listener()
	return ears.global_position.distance_to(at) if ears != null else 0.0


func _take_player() -> AudioStreamPlayer2D:
	if not _idle_players.is_empty():
		return _idle_players.pop_back()
	var player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	# Buses are chosen here, not by Area2D.
	player.area_mask = 0
	player.process_physics_priority = AudioMixLock.PLAYERS
	_world_host.add_child(player)
	return player


func _release(voice: AudioVoice) -> void:
	if not _voices.erase(voice.id):
		return
	for connection: Dictionary in voice.player.finished.get_connections():
		voice.player.finished.disconnect(connection["callable"] as Callable)
	voice.player.stop()
	voice.player.stream = null
	_idle_players.append(voice.player)


# --- Sounds


func _pick_stream(def: AudioSoundDef) -> AudioStream:
	var asset: StringName = def.id
	if not def.variants.is_empty():
		asset = def.variants.pick_random()
		if asset == _last_variant.get(def.id, &""):
			asset = def.variants[(def.variants.find(asset) + 1) % def.variants.size()]
		_last_variant[def.id] = asset
	# Kept in memory, so that a footstep never waits for the disk.
	if not _streams.has(asset):
		_streams[asset] = Assets.sound(asset)
	return _streams[asset]


func _pitch(def: AudioSoundDef) -> float:
	return 1.0 + randf_range(-def.pitch_spread, def.pitch_spread)


func _apply_setting(id: StringName) -> void:
	for bus: StringName in VOLUME_BUSES:
		if String(id) == SETTING_PREFIX + String(bus).to_lower():
			var index: int = AudioServer.get_bus_index(bus)
			var amount: float = Settings.number(id)
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(amount, 0.0001)))
			AudioServer.set_bus_mute(index, amount <= 0.0)
