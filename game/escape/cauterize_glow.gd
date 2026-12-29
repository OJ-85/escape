class_name CauterizeGlow
extends CanvasLayer
## The strike seen from far away, while the player is on the last step of a route: engines, a
## shudder in the ground and an orange glow that swells and fades. It harms nobody yet.

const LAYER: int = 5
const JETS: StringName = &"sfx.buffer.far_jets"
const BLAST: StringName = &"sfx.weapon.explosion"
const COLOUR: Color = Color(1.0, 0.45, 0.14)

var is_running: bool = false

var _glow: ColorRect = ColorRect.new()
var _until_next: float = 0.0
## How far into the glow, in seconds.
var _since: float = 1000.0
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _tuning: TuningTable = Content.tuning(&"escape")


func _ready() -> void:
	layer = LAYER
	_glow.color = Color(COLOUR, 0.0)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_glow)


func _process(delta: float) -> void:
	_since += delta
	_until_next -= delta
	if is_running and _until_next <= 0.0:
		_strike()
	var rise: float = _tuning.number("strike.rise_seconds")
	var share: float = minf(_since / rise, 1.0) * exp(-maxf(_since - rise, 0.0))
	var strength: float = _tuning.number("strike.glow") * Settings.number(WeatherLightning.FLASHES)
	_glow.color.a = share * strength


func _strike() -> void:
	_since = 0.0
	_until_next = _random.randf_range(
		_tuning.number("strike.every_least"), _tuning.number("strike.every_most")
	)
	Events.fx.shake_requested.emit(_tuning.number("strike.shake"), 1.2)
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		return
	var away: Vector2 = Vector2.from_angle(_random.randf() * TAU)
	for sound: StringName in [JETS, BLAST]:
		var at: Vector2 = player.global_position + away * Units.m(_tuning.number("strike.far_m"))
		Services.audio.play_at(sound, at, LevelBody.level_of(player))
