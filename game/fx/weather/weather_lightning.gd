class_name WeatherLightning
extends DirectionalLight2D
## Lightning and its thunder. It is only a picture and a sound: nothing sees better by it.
## It casts no shadows, because the engine draws those of the sky endlessly long.

const THUNDER: StringName = &"sfx.world.thunder"
const FLASHES: StringName = &"setting.accessibility.flashes"

## How far into the flash, in seconds. Negative when there is none.
var _since: float = -1.0
var _until_next: float = 0.0
var _until_thunder: float = -1.0
## Looks only, so it stays out of the run's own randomness.
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _tuning: TuningTable = Content.tuning(&"weather")


func _init() -> void:
	color = Color(0.78, 0.86, 1.0)
	enabled = false
	range_z_min = -4096
	range_z_max = 4096
	height = 0.6
	range_item_cull_mask = (
		Layers.light_bit(Layers.Level.STREET) | Layers.light_bit(Layers.Level.ROOF)
	)
	_wait()


func _process(delta: float) -> void:
	_run_thunder(delta)
	if _since >= 0.0:
		_since += delta
	else:
		var storm: float = (get_parent() as WeatherSystem).storm()
		if storm > 0.0:
			_until_next -= delta * storm
			if _until_next <= 0.0:
				strike()
	_show()


## A flash now, with thunder after it. Nothing flashes when the player has turned that off.
func strike() -> void:
	_since = 0.0
	rotation = _random.randf() * TAU
	_until_thunder = _random.randf_range(
		_tuning.number("storm.thunder_after_least"), _tuning.number("storm.thunder_after_most")
	)
	_wait()


## Brightness of a flash: a short stroke, a gap, then a longer one that fades.
static func stroke(seconds: float) -> float:
	if seconds < 0.0:
		return 0.0
	var first: float = 0.6 * (1.0 - smoothstep(0.02, 0.09, seconds))
	var second: float = smoothstep(0.13, 0.15, seconds) * exp(-(seconds - 0.15) * 7.0)
	return maxf(first, second)


func _show() -> void:
	var share: float = stroke(_since)
	if _since > 0.2 and share < 0.01:
		_since = -1.0
		share = 0.0
	energy = share * _tuning.number("storm.flash") * Settings.number(FLASHES) * _indoors()
	enabled = energy > 0.0


func _indoors() -> float:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		return 1.0
	for node: Node in get_tree().get_nodes_in_group(InteriorShade.GROUP):
		var room: InteriorShade = node as InteriorShade
		if room.level == LevelBody.level_of(player) and room.covers(player.global_position):
			return _tuning.number("storm.flash_indoors")
	return 0.0 if LevelBody.level_of(player) == Layers.Level.BELOW else 1.0


func _run_thunder(delta: float) -> void:
	if _until_thunder < 0.0:
		return
	_until_thunder -= delta
	if _until_thunder < 0.0:
		var view: Transform2D = get_canvas_transform().affine_inverse()
		var middle: Vector2 = view * get_viewport_rect().get_center()
		var away: Vector2 = Vector2.from_angle(_random.randf() * TAU)
		var far: float = Units.m(_tuning.number("storm.thunder_distance_m"))
		Services.audio.play_at(THUNDER, middle + away * far, Layers.Level.STREET)


func _wait() -> void:
	_until_next = _random.randf_range(
		_tuning.number("storm.every_least"), _tuning.number("storm.every_most")
	)
