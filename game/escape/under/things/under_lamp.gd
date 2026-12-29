class_name UnderLamp
extends UnderThing
## An `under_lamp section=<name>` marker: an old lamp that burns while its section has current,
## and flickers when that runs low.

var section: StringName = &""

var _light: WorldLight = WorldLight.new()
var _tuning: TuningTable = Content.tuning(&"under")


func map_setup(from: MapMarker) -> void:
	super(from)
	section = StringName(marker.text("section"))


func _ready() -> void:
	show_sprite(&"sprite.dens.lamp")
	_light.color = Color("#ffcf8a")
	_light.radius_m = _tuning.number("lamps.radius_m")
	_light.brightness = _tuning.number("lamps.brightness")
	add_child(_light)
	_process(0.0)


func _process(_delta: float) -> void:
	var share: float = system().current_left.share(section)
	_light.enabled = share > 0.0
	var is_low: bool = share < _tuning.number("lamps.flicker_below")
	if is_low != (_light.flicker > 0.0):
		_light.flicker = _tuning.number("lamps.flicker") if is_low else 0.0
		_light.refresh()
