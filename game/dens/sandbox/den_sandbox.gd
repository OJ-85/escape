class_name DenSandbox
extends Sandbox
## A yard with the way into one den. The player starts at the bottom of the stairs, or above
## them when `starts_inside` is off.

const WAYS_APART_M: float = 3.0

@export var den_id: StringName = &"den.millrace.clinic"
@export var starts_inside: bool = true
## Where the heart lies. Left empty, the seed decides.
@export var spot: String = ""

var _entrance: DenEntrance = null
var _ways: Array[DenWay] = []


func _ready() -> void:
	super()
	_entrance = (
		(load("res://game/dens/den_entrance.tscn") as PackedScene).instantiate() as DenEntrance
	)
	_entrance.den_id = den_id
	world.spawn(_entrance, Vector2.ZERO, Layers.Level.STREET)
	var den: DenDef = Content.registry(&"dens").get_def(den_id) as DenDef
	var beside: float = 0.0
	for each: String in den.ways:
		beside += WAYS_APART_M
		var way: DenWay = DenWay.new()
		way.den_id = den_id
		way.way = StringName(each)
		world.spawn(way, Vector2(Units.m(beside), 0.0), Layers.Level.STREET)
		_ways.append(way)
	if starts_inside:
		DenSystem.current(get_tree()).enter(den, Vector2.ZERO, &"", spot)


## On a real map the street is not drawn from below.
func _process(_delta: float) -> void:
	var is_above: bool = not DenSystem.current(get_tree()).is_open()
	_entrance.visible = is_above
	for way: DenWay in _ways:
		way.visible = is_above
