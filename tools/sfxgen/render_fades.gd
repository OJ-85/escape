extends Node
## Plays a fixed programme of music fades while the engine records its own output.
## Run by check.sh. The first part uses plain tones, in which any click stands out. After that
## come the end and the start of the real suite and of each looped effect, to hear their seams.

const RATE: int = 44100
const TONES: Dictionary[StringName, int] = {
	&"explore": 110, &"tension": 165, &"chase": 220, &"siege": 294
}
const SEAM_LEAD: float = 1.5
## Seconds and what to do then. analyse_fades.py knows the time at which the seam part starts.
const PROGRAMME: Array[Array] = [
	[0.0, "set_suite", &"test.a"],
	[0.2, "set_layer", &"explore", 1.0],
	[1.5, "set_layer", &"chase", 1.0],
	[1.6, "set_layer", &"explore", 0.0],
	[2.0, "set_layer", &"siege", 1.0],
	[2.3, "set_layer", &"chase", 0.0],
	[2.5, "set_layer", &"tension", 1.0],
	[3.0, "set_suite", &"test.b"],
	[5.0, "set_suite", &""],
]
## analyse_fades.py knows these times too.
const SEAM_AT: float = 10.0
const LOOPS_AT: float = 13.5
const LOOP_SECONDS: float = 1.0
const LOOPS: Array[StringName] = [
	&"sfx.world.generator",
	&"sfx.world.fire",
	&"sfx.ambience.wind",
	&"sfx.ambience.night",
	&"sfx.ambience.interior",
	&"sfx.ambience.sewer",
	&"sfx.ambience.rain",
]
## The players must be gone before the recording ends, or the engine reports them as leaks.
const END_AT: float = 20.8

var _tones: Tones = Tones.new()
var _real: AudioMusic = null
var _loop: AudioStreamPlayer = AudioStreamPlayer.new()
var _time: float = 0.0
var _next: int = 0
var _seam_played: bool = false
var _next_loop: int = 0


class Tones:
	extends AudioMusic

	func _stream_of(id: StringName) -> AudioStream:
		var layer: StringName = StringName(String(id).get_extension())
		if not TONES.has(layer):
			return null
		var hertz: int = TONES[layer]
		var data: PackedByteArray = []
		# The engine reads a little past the end of a loop, so the wave goes on there.
		data.resize((RATE + 16) * 2)
		for index: int in RATE + 16:
			data.encode_s16(index * 2, roundi(6000.0 * sin(TAU * hertz * index / RATE)))
		var stream: AudioStreamWAV = AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = RATE
		stream.data = data
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = RATE
		return stream


func _ready() -> void:
	# Only the sound matters, so nothing is drawn.
	RenderingServer.render_loop_enabled = false
	add_child(_tones)
	add_child(_loop)


func _process(delta: float) -> void:
	while _next < PROGRAMME.size() and _time >= (PROGRAMME[_next][0] as float):
		_tones.callv(PROGRAMME[_next][1] as String, PROGRAMME[_next].slice(2))
		_next += 1
	if not _seam_played and _time >= SEAM_AT:
		_seam_played = true
		_play_seam()
	if _next_loop < LOOPS.size() and _time >= LOOPS_AT + _next_loop * LOOP_SECONDS:
		_play_loop(LOOPS[_next_loop])
		_next_loop += 1
	if _time >= END_AT:
		_loop.free()
		set_process(false)
	_time += delta


func _play_seam() -> void:
	_real = AudioMusic.new()
	add_child(_real)
	_real.set_suite(&"music.millrace")
	for layer: StringName in AudioMusic.LAYERS:
		_real.set_layer(layer, 1.0)
	AudioServer.lock()
	for player: AudioStreamPlayer in _real.get_children():
		player.seek(player.stream.get_length() - SEAM_LEAD)
	AudioServer.unlock()


## Half a second before the seam and half a second after it.
func _play_loop(id: StringName) -> void:
	if is_instance_valid(_real):
		_real.free()
	_loop.stream = Assets.sound(id)
	_loop.play(_loop.stream.get_length() - LOOP_SECONDS / 2.0)
