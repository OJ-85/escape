class_name AudioSandboxSource
extends Node2D
## Something that makes a sound and a noise in a sandbox: always, or every few seconds.

@export var sound: StringName = &""
@export var noise: StringName = &""
## 0 plays the sound once, at the start. Meant for loops.
@export var every_seconds: float = 0.0

var voice: int = AudioService.NO_VOICE

var _left: float = 0.0


func _ready() -> void:
	# The sandbox moves this node into the world first.
	if every_seconds <= 0.0:
		trigger.call_deferred()
	else:
		_left = every_seconds


func _physics_process(delta: float) -> void:
	if every_seconds <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_left = every_seconds
		trigger()


func trigger() -> void:
	if sound != &"":
		voice = Services.audio.play_on(sound, self)
	if noise != &"":
		NoiseEmitter.of(self).emit_noise(noise)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 6.0, Color.ORANGE)
