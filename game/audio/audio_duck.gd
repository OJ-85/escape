class_name AudioDuck
extends RefCounted
## Lowers the music for a moment under sounds that warn the player or speak to them, so that it
## never covers them. `music.duck` in content/tuning/audio.json names those sounds.

var _tuning: TuningTable = Content.tuning(&"audio")
var _hold: float = 0.0
## From 0, untouched, to 1, fully lowered.
var _amount: float = 0.0
var _known: Dictionary[StringName, bool] = {}


## Call it for every sound that starts. `distance_share` is how far away it is, as a share of how
## far it can be heard: what is hardly audible does not need room.
func hear(def: AudioSoundDef, seconds: float, distance_share: float = 0.0) -> void:
	if distance_share <= _tuning.number("music.duck.share_of_reach") and matters(def.id):
		# A long sound holds the music down to its end, but a cry that fades out does not.
		_hold = maxf(_hold, maxf(seconds * 0.7, _tuning.number("music.duck.hold_seconds")))


func matters(sound: StringName) -> bool:
	if not _known.has(sound):
		_known[sound] = false
		for pattern: String in _tuning.table("music.duck")["sounds"]:
			if String(sound).match(pattern):
				_known[sound] = true
	return _known[sound]


## How many decibels the music has to give way right now.
func advance(delta: float) -> float:
	var is_held: bool = _hold > 0.0
	_hold = maxf(_hold - delta, 0.0)
	var time: String = "music.duck.attack_seconds" if is_held else "music.duck.release_seconds"
	_amount = move_toward(_amount, 1.0 if is_held else 0.0, delta / _tuning.number(time))
	return _amount * _tuning.number("music.duck.db")
