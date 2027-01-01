class_name MapLight
extends Node2D
## A `light` marker of a map. Lamps under the open sky come on one by one at dusk, which warns
## that night is near, and go out in the morning. Those in rooms and below ground burn always.

## Off during a power cut.
var has_power: bool = true:
	set(value):
		has_power = value
		_switch()

## The generator of a hideout feeds it, so a power cut in the street does not reach it.
var on_generator: bool = false
## Where it hangs. Set before the node enters the tree.
var marker: MapMarker = null

var _is_outside: bool = false
## Share of the lamps that come on before this one, from 0 to 1.
var _turn: float = 0.0

@onready var _light: WorldLight = $Light


func map_setup(from: MapMarker) -> void:
	marker = from


func _ready() -> void:
	_light.color = Color.html(marker.text("colour", "#ffffff"))
	_light.radius_m = marker.props.get("radius_m", _light.radius_m) as float
	_light.uv = 1.0 if (marker.props.get("uv", false) as bool) else 0.0
	_light.flicker = marker.props.get("flicker", 0.0) as float
	_is_outside = _light.uv <= 0.0 and is_under_the_sky(marker)
	_light.fixture = pattern(marker, _is_outside)
	_light.refresh()
	_turn = (hash(marker.save_id) % 1000) / 1000.0
	set_process(_is_outside)
	_switch()


func _process(_delta: float) -> void:
	_switch()


## Below ground or in a windowless room the bulb has a wire guard. The two
## window patterns stay put when the same room streams back in.
static func pattern(lamp: MapMarker, outside: bool) -> StringName:
	if not outside and lamp.level != Layers.Level.BELOW:
		var reach: float = lamp.props.get("radius_m", 6.)
		for pane: MapMarker in lamp.location.markers(&"window"):
			if pane.level == lamp.level and pane.cell.distance_to(lamp.cell) <= reach:
				return (
					&"sprite.fx.light_slats"
					if hash(lamp.save_id) & 1
					else &"sprite.fx.light_window"
				)
	return &"sprite.fx.light_cage"


## Whether a lamp burns at an hour. `turn` is its place in the row, from 0 to 1.
static func burns_at(hour: float, turn: float) -> bool:
	var tuning: TuningTable = Content.tuning(&"senses")
	var from: float = lerpf(
		tuning.number("lights.on_from_hour"), tuning.number("lights.on_until_hour"), turn
	)
	var minutes: float = (hour - from) * 60.0
	if minutes >= 0.0 and minutes < tuning.number("lights.stutter_minutes"):
		# It catches at the third try, or without any fuss for eyes that cannot bear it.
		if AccessFlash.is_calm():
			return true
		return fmod(minutes, 1.0) < 0.35
	return hour >= from or hour < tuning.number("lights.off_hour")


static func is_under_the_sky(lamp: MapMarker) -> bool:
	if lamp.level == Layers.Level.BELOW:
		return false
	for room: MapMarker in lamp.location.markers(&"room"):
		var size: PackedStringArray = room.text("size").split("x")
		var area: Rect2i = Rect2i(room.cell, Vector2i(size[0].to_int(), size[1].to_int()))
		if room.level == lamp.level and area.has_point(lamp.cell):
			return false
	return true


func _switch() -> void:
	if not is_node_ready():
		return
	var is_wired: bool = marker.props.get("powered", true)
	var is_time: bool = not _is_outside or burns_at(GameClock.hour(), _turn)
	_light.enabled = is_wired and has_power and is_time
