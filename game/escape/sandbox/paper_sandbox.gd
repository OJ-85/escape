class_name PaperSandbox
extends Sandbox
## Checkpoint 9 without the region around it. The player stands on the road in the west.
## `disguise on` puts on the uniform.

const START: Vector2i = Vector2i(3, 41)

var checkpoint: MapLocation = null


func _ready() -> void:
	checkpoint = $Checkpoint as MapLocation
	player_position = checkpoint.cell_to_world(START)
	super()
	WorldStreamer.current(get_tree()).load_now(player_position)
