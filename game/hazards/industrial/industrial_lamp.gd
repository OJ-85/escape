class_name IndustrialLamp
extends IndustrialThing
## A `power_lamp circuit=<name> [radius_m=] [colour=]` marker: a lamp that burns while its
## circuit is fed.

var circuit: StringName = &""

var _light: WorldLight = WorldLight.new()


func _init() -> void:
	super()
	add_child(_light)


func map_setup(from: MapMarker) -> void:
	super(from)
	circuit = StringName(from.text("circuit"))
	_light.radius_m = from.props.get("radius_m", 7.0) as float
	_light.color = Color.html(from.text("colour", "#dfe8ff"))
	_light.brightness = _tuning.number("power.lamp_brightness")


func _ready() -> void:
	show_sprite(&"sprite.dens.lamp")
	_process(0.0)


func _process(_delta: float) -> void:
	_light.enabled = plant.is_live(circuit)
