extends Sandbox
## The impact range at dusk with Gavel over it. The player comes in from the west.

const FIELD: PackedScene = preload("res://content/locations/buffer/gavel_field.tscn")
const START: Vector2i = Vector2i(20, 20)

var field: MapLocation = null


func _ready() -> void:
	field = FIELD.instantiate() as MapLocation
	add_child(field)
	player_position = field.cell_to_world(START)
	super()


func gavel() -> Gavel:
	return get_tree().get_first_node_in_group(Gavel.GROUP) as Gavel
