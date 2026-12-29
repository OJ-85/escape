class_name PlayerCamera
extends Camera2D
## Follows the player, looks ahead towards the aim, zooms and shakes.
## Shake it with Events.fx.shake_requested, push it with Events.fx.kick_requested.
## Zoom it with set_zoom_factor.

## The player tells the camera what to look at, so it does not need to know the player.
var aim_reach: Vector2 = Vector2.ZERO
var motion: Vector2 = Vector2.ZERO

var _tuning: TuningTable = Content.tuning(&"player")
var _zoom_factors: Dictionary[StringName, float] = {}
var _ahead: Vector2 = Vector2.ZERO
var _shakes: Array[Shake] = []
var _shake_time: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _noise: FastNoiseLite = FastNoiseLite.new()


class Shake:
	var strength: float = 0.0
	var seconds: float = 0.0
	var left: float = 0.0


func _ready() -> void:
	_noise.frequency = 1.0
	zoom = Vector2.ONE * target_zoom()
	Events.fx.shake_requested.connect(shake)
	Events.fx.kick_requested.connect(kick)


func _process(delta: float) -> void:
	var ahead: Vector2 = aim_reach * Units.m(_tuning.number("camera.aim_ahead_m"))
	ahead += motion.limit_length(1.0) * Units.m(_tuning.number("camera.move_ahead_m"))
	_ahead = _ahead.lerp(ahead, _blend("camera.follow_rate", delta))
	_kick = _kick.lerp(Vector2.ZERO, _blend("camera.kick_return_rate", delta))
	if _kick.length() < 0.1:
		_kick = Vector2.ZERO
	offset = _ahead + _kick + _shake_offset(delta)
	zoom = zoom.lerp(Vector2.ONE * target_zoom(), _blend("camera.zoom_rate", delta))


## Above 1 moves closer, below 1 shows more. Factors of several sources multiply.
func set_zoom_factor(source: StringName, factor: float) -> void:
	_zoom_factors[source] = maxf(factor, 0.1)


func clear_zoom_factor(source: StringName) -> void:
	_zoom_factors.erase(source)


func target_zoom() -> float:
	var width: float = ProjectSettings.get_setting("display/window/size/viewport_width") as float
	var result: float = width / Units.m(_tuning.number("camera.view_width_m"))
	for factor: float in _zoom_factors.values():
		result *= factor
	return result


## Strength from 0 to 1. It fades out over the given time.
func shake(strength: float, seconds: float) -> void:
	if strength <= 0.0 or seconds <= 0.0:
		return
	var added: Shake = Shake.new()
	added.strength = minf(strength, 1.0)
	added.seconds = seconds
	added.left = seconds
	_shakes.append(added)


## Pushes the view once and lets it swing back. The strongest push counts.
func kick(direction: Vector2, strength: float) -> void:
	var amount: float = clampf(strength, 0.0, 1.0)
	amount *= Settings.number(&"setting.accessibility.screen_shake")
	var push: Vector2 = direction.normalized() * amount * Units.m(_tuning.number("camera.kick_m"))
	if push.length() > _kick.length():
		_kick = push


## The strongest shake counts, so many small ones never add up to a violent one.
func shake_strength() -> float:
	var strongest: float = 0.0
	for each: Shake in _shakes:
		strongest = maxf(strongest, each.strength * each.left / each.seconds)
	return strongest * Settings.number(&"setting.accessibility.screen_shake")


func _shake_offset(delta: float) -> Vector2:
	for each: Shake in _shakes:
		each.left -= delta
	_shakes = _shakes.filter(func(each: Shake) -> bool: return each.left > 0.0)
	if _shakes.is_empty():
		return Vector2.ZERO
	_shake_time += delta * _tuning.number("camera.shake_speed")
	var wobble: Vector2 = Vector2(
		_noise.get_noise_2d(_shake_time, 0.0), _noise.get_noise_2d(0.0, _shake_time)
	)
	return wobble * shake_strength() * Units.m(_tuning.number("camera.shake_m"))


## The same smoothing at every frame rate.
func _blend(rate_key: String, delta: float) -> float:
	return 1.0 - exp(-_tuning.number(rate_key) * delta)
