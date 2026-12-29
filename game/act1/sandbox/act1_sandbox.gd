extends Sandbox
## The church hall with the people of Act 1, without the walk there. `talk dialogue.act1.<name>`
## in the console opens any conversation, and `radio dialogue.act1.<name>` plays any message.

## Where the player stands: in the hall, between the beds.
const HALL: Vector2i = Vector2i(26, 14)


func _ready() -> void:
	var hall: MapLocation = $Church as MapLocation
	player_position = hall.cell_to_world(HALL)
	super()
	WorldStreamer.current(get_tree()).load_now(player_position)
	NpcSystem.current(get_tree()).update()


## `talk` names a conversation to open, with whom it is, and the picture is of its first line.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	Settings.set_value(DialogueScreen.REVEAL, false)
	super(params)
	if params.has("talk"):
		var def: DialogueDef = DialogueDef.find(StringName(params["talk"] as String))
		DialogueStage.current(get_tree()).open(def.id, def.npc)
		for _press: int in int(params.get("presses", 0.0) as float):
			DialogueStage.current(get_tree()).screen.runner.advance()
		DialogueStage.current(get_tree()).screen.show_now()
