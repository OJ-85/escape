class_name HumanChant
extends RefCounted
## The Choir's weapon: a call that brings every infected in earshot to the fight. It takes
## seconds in which the acolyte stands still, and a stagger ends it before anybody hears.

var _body: Human = null
var _rest: float = 0.0
var _left: float = 0.0
var _tuning: TuningTable = Content.tuning(&"humans")


func _init(body: Human) -> void:
	_body = body


func is_going() -> bool:
	return _left > 0.0


func interrupt() -> void:
	_left = 0.0


## Returns true while it chants instead of moving. Called a few times a second in a fight.
func think(delta: float) -> bool:
	if _body.traits.chant_rest_s <= 0.0:
		return false
	_rest -= delta
	if is_going():
		_left -= delta
		if _left > 0.0:
			return true
		_body.rig.show_mood(_body)
		NoiseEmitter.of(_body).emit_noise(&"noise.humans.chant")
		return false
	var gap: float = _body.global_position.distance_to(_body.senses.last_known)
	if _rest > 0.0 or not _body.senses.sees_target:
		return false
	if gap < Units.m(_tuning.number("chant.from_m")):
		return false
	_rest = _body.traits.chant_rest_s
	_left = _tuning.number("chant.seconds")
	_body.mover.stop()
	_body.rig.set_stance(&"chant")
	_body.say(&"chant")
	_body.play(&"sfx.humans.chant")
	return true
