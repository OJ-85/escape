class_name IndustrialLamp
extends IndustrialThing
## A `power_lamp circuit=<name> [radius_m=] [colour=]` marker: a lamp that burns while its
## circuit is fed.

## By day a lamp under the open sky still shows that its circuit lives, but lights little.
const BY_DAY: float = 0.25

var circuit: StringName = &""

var _is_outside: bool = false
var _light: WorldLight = WorldLight.new()


func _init() -> void:
	super()
	add_child(_light)


func map_setup(from: MapMarker) -> void:
	super(from)
	circuit = StringName(from.text("circuit"))
	_light.radius_m = from.props.get("radius_m", 7.0) as float
	_light.color = Color.html(from.text("colour", "#dfe8ff"))
	_is_outside = MapLight.is_under_the_sky(from)
	_light.brightness = _tuning.number("power.lamp_brightness")


func _ready() -> void:
	show_sprite(&"sprite.dens.lamp")
	_process(0.0)


func _process(_delta: float) -> void:
	_light.enabled = plant.is_live(circuit)
	if _light.enabled and _is_outside:
		var daylight: float = AmbientLight.sky_exposure(
			GameClock.phase(), GameClock.phase_progress()
		)
		_light.energy = _light.brightness * lerpf(1.0, BY_DAY, daylight)
