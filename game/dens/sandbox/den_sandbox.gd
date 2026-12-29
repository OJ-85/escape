class_name DenSandbox
extends Sandbox
## A yard with the way into one den. The player starts at the bottom of the stairs, or above
## them when `starts_inside` is off.

@export var den_id: StringName = &"den.millrace.clinic"
@export var starts_inside: bool = true

var _entrance: DenEntrance = null


func _ready() -> void:
	super()
	_entrance = (
		(load("res://game/dens/den_entrance.tscn") as PackedScene).instantiate() as DenEntrance
	)
	_entrance.den_id = den_id
	world.spawn(_entrance, Vector2.ZERO, Layers.Level.STREET)
	if starts_inside:
		var den: DenDef = Content.registry(&"dens").get_def(den_id) as DenDef
		DenSystem.current(get_tree()).enter(den, Vector2.ZERO)


## On a real map the street is not drawn from below.
func _process(_delta: float) -> void:
	_entrance.visible = not DenSystem.current(get_tree()).is_open()
