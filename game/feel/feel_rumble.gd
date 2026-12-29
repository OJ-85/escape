class_name FeelRumble
extends Node
## Vibrates the gamepad in the player's hands. A world system.
## Whatever shakes the view is also felt, so weapons and blasts need nothing of their own.

const SETTING: StringName = &"setting.accessibility.rumble"

## Replaced in tests, which have no gamepad.
var start: Callable = _start_joy
var stop: Callable = _stop_joy

var _tuning: TuningTable = Content.tuning(&"feel")
var _strength: float = 0.0
var _left: float = 0.0


func _ready() -> void:
	Events.fx.shake_requested.connect(_on_shake)
	Events.combat.entity_damaged.connect(_on_damaged)
	Events.player.traversal_performed.connect(_on_traversal)
	Events.player.died.connect(_on_died)


func _exit_tree() -> void:
	if _left > 0.0:
		stop.call()


func _process(delta: float) -> void:
	_left = maxf(_left - delta / maxf(Engine.time_scale, 0.01), 0.0)


## The strengths of the light and the heavy motor go from 0 to 1.
## A weaker request never cuts a stronger one short.
func rumble(light: float, heavy: float, seconds: float) -> void:
	var service: UiService = UiService.current()
	if service == null or not service.is_gamepad():
		return
	var scale: float = Settings.number(SETTING)
	var strength: float = maxf(light, heavy) * scale
	if strength <= 0.0 or seconds <= 0.0 or (_left > 0.0 and strength < _strength):
		return
	_strength = strength
	_left = seconds
	start.call(service.joy, minf(light * scale, 1.0), minf(heavy * scale, 1.0), seconds)


## Plays a named entry of the tuning file.
func play(id: String) -> void:
	rumble(
		_tuning.number(id + ".light"),
		_tuning.number(id + ".heavy"),
		_tuning.number(id + ".seconds")
	)


func _on_shake(strength: float, seconds: float) -> void:
	rumble(
		strength * _tuning.number("shake.light"),
		strength * _tuning.number("shake.heavy"),
		seconds * _tuning.number("shake.seconds_scale")
	)


func _on_damaged(entity: Node, info: DamageInfo) -> void:
	# Bleeding and hunger take a little all the time, which would never stop buzzing.
	if entity.is_in_group(Groups.PLAYER) and info.amount >= _tuning.number("hurt.minimum"):
		play("hurt")


func _on_traversal(move: StringName) -> void:
	if _tuning.table("moves").has(String(move)):
		play("moves.%s" % move)


func _on_died(_info: DamageInfo) -> void:
	play("died")


func _start_joy(joy: int, light: float, heavy: float, seconds: float) -> void:
	Input.start_joy_vibration(joy, light, heavy, seconds)


func _stop_joy() -> void:
	Input.stop_joy_vibration(UiService.current().joy)
