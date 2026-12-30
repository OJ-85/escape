class_name ArtRigAnimation
extends RefCounted
## One animation of a rig, turned into evenly spaced samples so that playing it is cheap.
## A sample is an offset from the rest pose: x and y in world units, z in radians.

enum Mode { GAIT, STANCE, ACTION, HOLD }

const SAMPLES: int = 32
const MODES: Dictionary[String, Mode] = {
	"gait": Mode.GAIT, "stance": Mode.STANCE, "action": Mode.ACTION, "hold": Mode.HOLD
}

var mode: Mode = Mode.STANCE
var seconds: float = 1.0
## World units covered by one cycle, or 0 when it runs on time.
var stride: float = 0.0
## The share of a blow at which it lands, or 0 for everything that is not a blow.
var strike: float = 0.0
## The share of a blow at which it is drawn back furthest: the last key before the strike.
var drawn: float = 0.0

var _targets: PackedInt32Array = []
var _samples: Array[PackedVector3Array] = []


## `targets` gives the index of every part that can move.
func _init(data: Dictionary, targets: Dictionary[StringName, int]) -> void:
	mode = MODES[data["mode"] as String]
	seconds = data.get("seconds", 1.0) as float
	strike = data.get("strike", 0.0) as float
	stride = Units.m(data.get("stride_m", 0.0) as float)
	for track: Dictionary in data["tracks"]:
		var target: StringName = StringName(track["target"] as String)
		if not targets.has(target):
			push_error("A rig animation moves the unknown part '%s'" % target)
			continue
		for key: Array in track["keys"] as Array:
			if key[0] as float < strike:
				drawn = maxf(drawn, key[0] as float)
		_targets.append(targets[target])
		_samples.append(_bake(track["keys"] as Array))


func loops() -> bool:
	return mode == Mode.GAIT or mode == Mode.STANCE


## Adds this animation to a pose, at a time from 0 to 1 and with a weight.
func add_to(pose: PackedVector3Array, time: float, weight: float) -> void:
	var at: float = clampf(time, 0.0, 1.0) * SAMPLES
	var index: int = mini(floori(at), SAMPLES - 1)
	var share: float = at - index
	for track: int in _targets.size():
		var samples: PackedVector3Array = _samples[track]
		pose[_targets[track]] += samples[index].lerp(samples[index + 1], share) * weight


## Eases in and out of every key, so poses never start or stop with a jerk.
func _bake(keys: Array) -> PackedVector3Array:
	var result: PackedVector3Array = []
	var key: int = 0
	for index: int in SAMPLES + 1:
		var time: float = float(index) / SAMPLES
		while key < keys.size() - 1 and _time(keys, key + 1) < time:
			key += 1
		var next: int = mini(key + 1, keys.size() - 1)
		var share: float = smoothstep(_time(keys, key), _time(keys, next), time)
		result.append(_offset(keys, key).lerp(_offset(keys, next), share if next != key else 0.0))
	return result


func _time(keys: Array, index: int) -> float:
	return (keys[index] as Array)[0] as float


func _offset(keys: Array, index: int) -> Vector3:
	var key: Array = keys[index]
	return Vector3(Units.m(key[1] as float), Units.m(key[2] as float), deg_to_rad(key[3] as float))
