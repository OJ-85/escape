class_name DenLamp
extends DenThing
## A `den_lamp circuit=<name> [radius_m=] [colour=]` marker: a lamp that burns while its
## breaker holds.

const GROUP: StringName = &"den_lamps"

var circuit: StringName = &""
var radius_m: float = 6.0

var _colour: Color = Color("#e6efe0")

@onready var _light: WorldLight = $Light


func map_setup(marker: MapMarker) -> void:
	circuit = StringName(marker.text("circuit"))
	radius_m = marker.props.get("radius_m", 6.0) as float
	_colour = Color.html(marker.text("colour", "#e6efe0"))


func _ready() -> void:
	add_to_group(GROUP)
	show_sprite(&"sprite.dens.lamp")
	_light.color = _colour
	_light.radius_m = radius_m
	_light.brightness = Content.tuning(&"dens").number("breaker.brightness")
	_light.refresh()
	_physics_process(0.0)


func _physics_process(_delta: float) -> void:
	_light.enabled = den().power.is_live(circuit)


func shines_on(point: Vector2) -> bool:
	if not den().power.is_live(circuit):
		return false
	if global_position.distance_to(point) > Units.m(radius_m):
		return false
	return SightQuery.is_clear(self, global_position, point, LevelBody.level_of(self))
