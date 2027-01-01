class_name WeatherSystem
extends Node2D
## Weather while a run is played. For regions with a sky in the tuning file it decides how much
## fog, rain and ash there is. In every region it draws what LightingSystem holds, so whoever
## calls `set_weather` gets a picture for it.

const GROUP: StringName = &"weather_system"
const QUALITY: StringName = &"setting.video.weather"

## Ash in the air, from 0 to 1. Fog and rain are in LightingSystem, because they change the rules.
var ash: float = 0.0
## How wet the ground is. It gets wet faster than it dries.
var wetness: float = 0.0
var lightning: WeatherLightning = WeatherLightning.new()

var _air: WeatherLayer = WeatherLayer.create(WeatherLayer.AIR)
var _ground: WeatherLayer = WeatherLayer.create(WeatherLayer.GROUND)
var _cover: WeatherCover = WeatherCover.new()
var _held: Variant = null
var _is_settled: bool = false
var _seconds: float = 0.0
var _river_shift := Vector2.ZERO
## The sky that was worked out last, and for which region and minute.
var _sky: Vector3 = Vector3.ZERO
var _sky_region: StringName = &""
var _sky_minute: int = -1
var _tuning: TuningTable = Content.tuning(&"weather")


static func current(tree: SceneTree) -> WeatherSystem:
	return tree.get_first_node_in_group(GROUP) as WeatherSystem


func _init() -> void:
	name = "Weather"
	add_to_group(GROUP)
	# After the camera and after everything that sets the weather.
	process_priority = 110


func _ready() -> void:
	add_child(_ground)
	add_child(_air)
	add_child(lightning)


func _physics_process(delta: float) -> void:
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	if lighting == null:
		return
	# The escape route has real currents, including cross waves and a still practice area.
	var run := RiverRun.current(get_tree())
	if run != null and run.is_open() and is_instance_valid(run.boat):
		_river_shift += run.boat.current * delta / Units.PER_METRE
	else:
		_river_shift = Vector2.ZERO
	var wanted: Variant = _wanted()
	if wanted == null:
		ash = move_toward(ash, 0.0, _tuning.number("change_per_second") * delta)
	else:
		_approach(lighting, wanted as Vector3, delta)
	_soak(lighting.rain, delta)
	_is_settled = true


func _process(delta: float) -> void:
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	if lighting == null:
		return
	_seconds += delta
	draw_now(lighting)


## Keeps this weather until `let_go`, for a set piece such as a night run in a storm.
func hold(fog: float, rain: float, new_ash: float = 0.0) -> void:
	_held = Vector3(fog, rain, new_ash).clamp(Vector3.ZERO, Vector3.ONE)


func let_go() -> void:
	_held = null


## Jumps to the weather that is wanted, instead of moving toward it.
func settle() -> void:
	_is_settled = false


## How much of a storm there is, from 0 to 1: only the heaviest rain is one.
func storm() -> float:
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	if lighting == null:
		return 0.0
	return smoothstep(_tuning.number("storm.from_rain"), 1.0, lighting.rain)


## Puts the layers over the screen as it is now.
func draw_now(lighting: LightingSystem) -> void:
	var level: Layers.Level = lighting.view_level
	var outside: bool = lighting.presented and level != Layers.Level.BELOW
	_ground.visible = outside
	_air.visible = outside and maxf(maxf(lighting.fog, lighting.rain), ash) > 0.005
	if not outside:
		return
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	_cover.follow(get_tree(), view.get_center(), level)
	var values: Dictionary[StringName, Variant] = {
		&"cover": _cover.texture,
		&"cover_corner": _cover.corner_m,
		&"seconds": _seconds,
		&"river_shift": _river_shift,
		&"fog": lighting.fog,
		&"rain": lighting.rain,
		&"ash": ash,
		&"wetness": wetness,
		&"storm": storm(),
		&"glow": 1.0 + lighting.fog * _glow("fog") + lighting.rain * _glow("rain"),
		&"is_plain": Settings.value(QUALITY) as String == "low",
		&"ash_cover": maxf(ash * _tuning.number("ash_settles"), _lying_ash()),
	}
	_ground.show_over(view, level, values)
	if _air.visible:
		_air.show_over(view, level, values)


## Beams show in the air, the more the more there is in it.
static func _glow(kind: String) -> float:
	return Content.tuning(&"senses").number("lights.glow_in_%s" % kind)


func _wanted() -> Variant:
	if _held != null:
		return _held
	var region: StringName = _region()
	if region == &"" or not WeatherSky.has(region):
		return null
	# The sky changes over hours, so once for each minute of the game is plenty.
	var minute: int = floori(GameClock.total_minutes())
	if region != _sky_region or minute != _sky_minute or not _is_settled:
		_sky = WeatherSky.at(region, minute)
		_sky_region = region
		_sky_minute = minute
	return _sky


func _approach(lighting: LightingSystem, wanted: Vector3, delta: float) -> void:
	# A loaded game or a journey starts in the weather, not before it.
	var step: float = _tuning.number("change_per_second") * delta if _is_settled else 1.0
	ash = move_toward(ash, wanted.z, step)
	var fog: float = move_toward(lighting.fog, wanted.x, step)
	var rain: float = move_toward(lighting.rain, wanted.y, step)
	if not is_equal_approx(fog, lighting.fog) or not is_equal_approx(rain, lighting.rain):
		lighting.set_weather(fog, rain)


func _soak(rain: float, delta: float) -> void:
	var wanted: float = smoothstep(0.0, 0.5, rain)
	var pace: String = "soak_per_second" if wanted > wetness else "dry_per_second"
	wetness = move_toward(wetness, wanted, _tuning.number(pace) * delta if _is_settled else 1.0)


## Ash that never leaves the ground of a region.
func _lying_ash() -> float:
	var region: StringName = _region()
	if region == &"" or not WeatherSky.has(region):
		return 0.0
	return _tuning.number("skies.%s.lying_ash" % String(region).trim_prefix("region."))


func _region() -> StringName:
	var play: RegionPlay = RegionPlay.current(get_tree())
	return play.plan.def.id if play != null and play.plan != null else &""
