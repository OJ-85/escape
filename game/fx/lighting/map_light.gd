class_name MapLight
extends Node2D
## A `light` marker of a map.

var _marker: MapMarker = null

@onready var _light: WorldLight = $Light


func map_setup(marker: MapMarker) -> void:
	_marker = marker


func _ready() -> void:
	_light.color = Color.html(_marker.text("colour", "#ffffff"))
	_light.radius_m = _marker.props.get("radius_m", _light.radius_m) as float
	_light.uv = 1.0 if (_marker.props.get("uv", false) as bool) else 0.0
	_light.flicker = _marker.props.get("flicker", 0.0) as float
	_light.enabled = _marker.props.get("powered", true) as bool
	_light.refresh()
