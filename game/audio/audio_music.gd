class_name AudioMusic
extends Node
## Plays music suites. The four layers of a suite run in step; only their volumes change.

const LAYERS: Array[StringName] = [&"explore", &"tension", &"chase", &"siege"]

var suite: StringName = &""

var _tuning: TuningTable = Content.tuning(&"audio")
var _wanted: Dictionary[StringName, float] = {}
var _levels: Dictionary[StringName, float] = {}
var _decks: Array[Deck] = []


## One suite. While suites change, the old one fades out under the new one.
class Deck:
	var suite: StringName = &""
	var gain: float = 0.0
	var players: Dictionary[StringName, AudioStreamPlayer] = {}


func _init() -> void:
	for layer: StringName in LAYERS:
		_wanted[layer] = 0.0
		_levels[layer] = 0.0


func _process(delta: float) -> void:
	for layer: StringName in LAYERS:
		var rises: bool = _wanted[layer] > _levels[layer]
		var time: float = _tuning.number("music.rise_seconds" if rises else "music.fall_seconds")
		_levels[layer] = move_toward(_levels[layer], _wanted[layer], delta / time)
	var suite_step: float = delta / _tuning.number("music.suite_fade_seconds")
	for deck: Deck in _decks:
		deck.gain = move_toward(deck.gain, 1.0 if deck.suite == suite else 0.0, suite_step)
		_apply_volume(deck)
		if _is_over(deck):
			for player: AudioStreamPlayer in deck.players.values():
				player.queue_free()
	_decks = _decks.filter(func(deck: Deck) -> bool: return not _is_over(deck))


## A suite `music.<name>` has the assets `music.<name>.explore` and so on.
func set_suite(id: StringName) -> void:
	if id == suite:
		return
	suite = id
	if id == &"" or id in playing_suites():
		return
	var deck: Deck = Deck.new()
	deck.suite = id
	for layer: StringName in LAYERS:
		var stream: AudioStream = _stream_of(StringName("%s.%s" % [id, layer]))
		if stream == null:
			continue
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = stream
		player.bus = &"Music"
		add_child(player)
		deck.players[layer] = player
	_decks.append(deck)
	_apply_volume(deck)
	# Without the lock, the audio thread could start some layers later than others.
	AudioServer.lock()
	for player: AudioStreamPlayer in deck.players.values():
		player.play()
	AudioServer.unlock()


## Starts the wanted suite if it could not play before, because its files were not here yet.
func try_again() -> void:
	_decks = _decks.filter(func(deck: Deck) -> bool: return not deck.players.is_empty())
	var id: StringName = suite
	suite = &""
	set_suite(id)


func set_layer(layer: StringName, intensity: float) -> void:
	if not _wanted.has(layer):
		push_error("Unknown music layer: %s" % layer)
		return
	_wanted[layer] = clampf(intensity, 0.0, 1.0)


## The intensity a layer is moving to.
func wanted(layer: StringName) -> float:
	return _wanted[layer]


## The intensity right now, in the middle of a fade.
func level(layer: StringName) -> float:
	return _levels[layer]


## The suites that can be heard, oldest first.
func playing_suites() -> Array[StringName]:
	var result: Array[StringName] = []
	for deck: Deck in _decks:
		result.append(deck.suite)
	return result


## Overridden by the render check, which needs plain tones.
func _stream_of(id: StringName) -> AudioStream:
	return null if AudioLateMusic.is_missing(id) else Assets.sound(id)


func _is_over(deck: Deck) -> bool:
	return deck.gain <= 0.0 and deck.suite != suite


func _apply_volume(deck: Deck) -> void:
	for layer: StringName in deck.players:
		var amount: float = maxf(_levels[layer] * deck.gain, 0.00001)
		AudioMixLock.set_volume(deck.players[layer], linear_to_db(amount))
