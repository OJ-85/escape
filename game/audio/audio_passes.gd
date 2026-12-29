class_name AudioPasses
extends RefCounted
## Decides when calm music plays. Silence is the default: a piece plays once, then only the
## place itself is heard for some minutes. Arriving, finding a place and dawn bring music early.
## The tuning is `music.passes` in content/tuning/audio.json.

var _tuning: TuningTable = Content.tuning(&"audio")
## Seconds left of the piece that plays.
var _left: float = 0.0
## Seconds of silence that are still to come.
var _pause: float = 0.0
var _since_music: float = INF


## `place` is a phase of the day or &"den". Returns true when a new piece starts now.
func advance(delta: float, place: StringName) -> bool:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			fall_silent(place)
		return false
	_since_music += delta
	_pause -= delta
	if _pause > 0.0:
		return false
	_left = _tuning.number("music.passes.seconds")
	_since_music = 0.0
	return true


func is_playing() -> bool:
	return _left > 0.0


## Something worth music has happened. It is not worth it right after the last piece.
func ask() -> void:
	if not is_playing() and _since_music >= _tuning.number("music.passes.rest_seconds"):
		_pause = 0.0


## Ends the piece. The next one waits as long as is usual here.
func fall_silent(place: StringName) -> void:
	_left = 0.0
	_since_music = 0.0
	var pause: Array = _tuning.table("music.passes.pause")[String(place)]
	# Not from a random stream of the game, because it changes nothing in it.
	_pause = randf_range(pause[0] as float, pause[1] as float)
