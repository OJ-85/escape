class_name MapLight
extends Node2D
## A `light` marker of a map. Lamps under the open sky come on one by one at dusk, which warns
## that night is near, and go out in the morning. Those in rooms and below ground burn always.

## Off during a power cut.
var has_power: bool = true:
	set(value):
		has_power = value
		_switch()

var _marker: MapMarker = null
var _is_outside: bool = false
## Share of the lamps that come on before this one, from 0 to 1.
var _turn: float = 0.0

@onready var _light: WorldLight = $Light


func map_setup(marker: MapMarker) -> void:
	_marker = marker


func _ready() -> void:
	_light.color = Color.html(_marker.text("colour", "#ffffff"))
	_light.radius_m = _marker.props.get("radius_m", _light.radius_m) as float
	_light.uv = 1.0 if (_marker.props.get("uv", false) as bool) else 0.0
	_light.flicker = _marker.props.get("flicker", 0.0) as float
	_light.refresh()
	_is_outside = _light.uv <= 0.0 and is_under_the_sky(_marker)
	_turn = (hash(_marker.save_id) % 1000) / 1000.0
	set_process(_is_outside)
	_switch()


func _process(_delta: float) -> void:
	_switch()


## Whether a lamp burns at an hour. `turn` is its place in the row, from 0 to 1.
static func burns_at(hour: float, turn: float) -> bool:
	var tuning: TuningTable = Content.tuning(&"senses")
	var from: float = lerpf(
		tuning.number("lights.on_from_hour"), tuning.number("lights.on_until_hour"), turn
	)
	var minutes: float = (hour - from) * 60.0
	if minutes >= 0.0 and minutes < tuning.number("lights.stutter_minutes"):
		# It catches at the third try.
		return fmod(minutes, 1.0) < 0.35
	return hour >= from or hour < tuning.number("lights.off_hour")


static func is_under_the_sky(marker: MapMarker) -> bool:
	if marker.level == Layers.Level.BELOW:
		return false
	for room: MapMarker in marker.location.markers(&"room"):
		var size: PackedStringArray = room.text("size").split("x")
		var area: Rect2i = Rect2i(room.cell, Vector2i(size[0].to_int(), size[1].to_int()))
		if room.level == marker.level and area.has_point(marker.cell):
			return false
	return true


func _switch() -> void:
	if not is_node_ready():
		return
	var is_wired: bool = _marker.props.get("powered", true)
	var is_time: bool = not _is_outside or burns_at(GameClock.hour(), _turn)
	_light.enabled = is_wired and has_power and is_time
