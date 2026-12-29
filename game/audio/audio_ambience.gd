class_name AudioAmbience
extends Node
## Background beds such as wind and rain. Several can sound at once and fade in and out.

var _tuning: TuningTable = Content.tuning(&"audio")
var _beds: Dictionary[StringName, Bed] = {}


class Bed:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	var volume_db: float = 0.0
	var amount: float = 0.0
	var wanted: float = 0.0


func _process(delta: float) -> void:
	var step: float = delta / _tuning.number("ambience.fade_seconds")
	for id: StringName in _beds.keys():
		var bed: Bed = _beds[id]
		bed.amount = move_toward(bed.amount, bed.wanted, step)
		if bed.amount <= 0.0 and bed.wanted <= 0.0:
			bed.player.queue_free()
			_beds.erase(id)
			continue
		var volume_db: float = bed.volume_db + linear_to_db(maxf(bed.amount, 0.0001))
		AudioMixLock.set_volume(bed.player, volume_db)


## Sets how loud a bed should become, from 0 to 1.
func set_bed(id: StringName, amount: float) -> void:
	if not _beds.has(id):
		if amount <= 0.0:
			return
		var stream: AudioStream = Assets.sound(id)
		if stream == null:
			return
		var bed: Bed = Bed.new()
		bed.volume_db = (Services.audio as AudioSystem).def_of(id).volume_db
		bed.player.stream = stream
		bed.player.bus = &"Ambience"
		bed.player.volume_db = linear_to_db(0.0001)  # unlocked: not playing yet
		add_child(bed.player)
		bed.player.play()
		_beds[id] = bed
	_beds[id].wanted = clampf(amount, 0.0, 1.0)


func wanted(id: StringName) -> float:
	return _beds[id].wanted if _beds.has(id) else 0.0


func silence() -> void:
	for bed: Bed in _beds.values():
		bed.wanted = 0.0
