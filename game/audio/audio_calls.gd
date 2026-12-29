class_name AudioCalls
extends Node
## Single sounds from far away, such as dogs, shots or a helicopter. They come at random from
## around the player and tell of a large country. Nothing in the world makes them.
##
## `calls` in content/tuning/audio.json lists them by phase of the day, with a weight for each.
## Every region adds some of its own, at any time.

var _tuning: TuningTable = Content.tuning(&"audio")
var _until_call: float = 0.0


func _ready() -> void:
	_until_call = _pause()


func _physics_process(delta: float) -> void:
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = _pause()
		call_out()


## Plays one that fits the time of day. Returns its ID, or &"" when nothing is heard there.
func call_out() -> StringName:
	var ears: Node2D = (Services.audio as AudioSystem).listener()
	if ears == null:
		return &""
	var level: Layers.Level = LevelBody.level_of(ears)
	if level == Layers.Level.BELOW:
		return &""
	var sound: StringName = pick(GameClock.phase(), AudioWorld.region())
	if sound != &"":
		var way: Vector2 = Vector2.from_angle(randf() * TAU)
		var far: float = Units.m(_tuning.number("calls.distance_m"))
		Services.audio.play_at(sound, ears.global_position + way * far, level)
	return sound


## Not from a random stream of the game, because it changes nothing in it.
func pick(phase: StringName, region: StringName = &"") -> StringName:
	var weights: Dictionary = {}
	weights.merge(_tuning.table("calls.by_phase").get(String(phase), {}) as Dictionary)
	weights.merge(_tuning.table("calls.by_region").get(String(region), {}) as Dictionary)
	var total: float = 0.0
	for weight: float in weights.values():
		total += weight
	var roll: float = randf() * total
	for sound: String in weights:
		roll -= weights[sound] as float
		if roll <= 0.0:
			return StringName(sound)
	return &""


func _pause() -> float:
	return randf_range(_tuning.number("calls.from_seconds"), _tuning.number("calls.to_seconds"))
