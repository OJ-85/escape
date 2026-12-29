class_name PaperSandbox
extends Sandbox
## Checkpoint 9 without the region around it. The player stands on the road in the west.
## `disguise on` puts on the uniform, and `paper` in the console starts the last step.

const START: Vector2i = Vector2i(3, 41)

## The ending screen, once there is one.
var ending: Node = null
var checkpoint: MapLocation = null


func _ready() -> void:
	checkpoint = $Checkpoint as MapLocation
	player_position = checkpoint.cell_to_world(START)
	super()
	WorldStreamer.current(get_tree()).load_now(player_position)
	Events.progress.ending_reached.connect(_on_ending_reached)


## A sandbox is not a run, so this does what the flow service would do.
func _on_ending_reached(ending_id: StringName) -> void:
	if ending != null:
		return
	GameFlow.force(GameFlow.State.ENDING)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	ending = Extensions.pick(&"scenes", &"ending").create() as Node
	ending.call(&"ending_setup", ending_id)
	add_child(ending)


## `at` is the cell where the player stands, facing `look` degrees.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super(params)
	if params.has("at"):
		var cell: Array = params["at"]
		var spot: Vector2i = Vector2i(int(cell[0] as float), int(cell[1] as float))
		player.call(&"place", checkpoint.cell_to_world(spot), Layers.Level.STREET)
		player.global_rotation = deg_to_rad(params.get("look", 0.0) as float)
		WorldStreamer.current(get_tree()).load_now(player.global_position)
