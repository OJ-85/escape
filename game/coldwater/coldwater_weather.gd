class_name ColdwaterWeather
extends Node
## Fog and rain over Coldwater Valley. The sky follows from the seed of the run and the hour alone,
## so a loaded game has the same weather. Between the trees the fog is thicker and it is darker
## to see, which is what makes the forest the forest.
##
## It only decides how much there is. What that does to sight, hearing and light is up to
## LightingSystem, and the picture to whatever listens to its `weather_changed`.

const REGION: StringName = &"region.coldwater"
const FOREST: String = "tile.coldwater.forest"
const MINUTES_PER_HOUR: float = 60.0
## Fog lies in the valley from before dawn until the sun is up.
const DAWN_REACH_HOURS: float = 3.0

## Fog in x and rain in y, as they are now. They move slowly toward what the hour asks for.
var shown: Vector2 = Vector2.ZERO

var _is_settled: bool = false
var _tuning: TuningTable = Content.tuning(&"coldwater")


func _physics_process(delta: float) -> void:
	var play: RegionPlay = RegionPlay.current(get_tree())
	if play == null or play.plan == null or play.plan.def.id != REGION:
		return
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	if player == null or lighting == null:
		return
	var wanted: Vector2 = sky_at(GameClock.total_minutes())
	if is_forest(play.fill, play.plan.world_to_cell(player.global_position)):
		wanted.x = minf(wanted.x + _tuning.number("weather.trees_fog"), 1.0)
	var step: float = _tuning.number("weather.change_per_second") * delta
	if not _is_settled:
		# A loaded game or a journey starts in the weather, not before it.
		step = 1.0
		_is_settled = true
	shown.x = move_toward(shown.x, wanted.x, step)
	shown.y = move_toward(shown.y, wanted.y, step)
	if not is_equal_approx(shown.x, lighting.fog) or not is_equal_approx(shown.y, lighting.rain):
		lighting.set_weather(shown.x, shown.y)


## Fog in x and rain in y at a time of `GameClock.total_minutes()`, out in the open.
static func sky_at(minutes: float) -> Vector2:
	var tuning: TuningTable = Content.tuning(&"coldwater")
	var slot: float = minutes / (tuning.number("weather.slot_hours") * MINUTES_PER_HOUR)
	var first: int = floori(slot)
	var sky: Vector2 = _slot(first).lerp(_slot(first + 1), smoothstep(0.0, 1.0, slot - first))
	# The clock counts its minutes from dawn, not from midnight.
	var since_dawn: float = fposmod(minutes / MINUTES_PER_HOUR, 24.0)
	var from_dawn: float = minf(since_dawn, 24.0 - since_dawn)
	var dawn: float = clampf(1.0 - from_dawn / DAWN_REACH_HOURS, 0.0, 1.0)
	return Vector2(minf(sky.x + dawn * tuning.number("weather.dawn_fog"), 1.0), sky.y)


static func is_forest(fill: RegionFill, cell: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, fill.size).has_point(cell):
		return false
	var tile: int = fill.tile(cell)
	return tile < fill.palette.size() and fill.palette[tile] == FOREST


static func _slot(index: int) -> Vector2:
	var tuning: TuningTable = Content.tuning(&"coldwater")
	var random: RandomNumberGenerator = Rng.fixed(&"coldwater_weather", StringName(str(index)))
	# Every number is drawn each time, so that tuning one value does not reshuffle the others.
	var is_clear: bool = random.randf() < tuning.number("weather.clear_share")
	var fog: float = random.randf() * tuning.number("weather.fog_most")
	var is_raining: bool = random.randf() < tuning.number("weather.rain_share")
	var rain: float = random.randf_range(0.3, 1.0) * tuning.number("weather.rain_most")
	return Vector2.ZERO if is_clear else Vector2(fog, rain if is_raining else 0.0)
