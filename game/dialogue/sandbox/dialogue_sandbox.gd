extends Sandbox
## A conversation with nobody in sight, to look at the screen.

const OPENING: StringName = &"dialogue.samples.mae"


func _ready() -> void:
	super()
	DialogueStage.current(get_tree()).open(OPENING, &"npc.samples.mae")


## Draws at the size of the real game. `presses` answers that many times before the picture.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	Settings.set_value(DialogueScreen.REVEAL, false)
	super(params)
	var runner: DialogueRunner = DialogueStage.current(get_tree()).screen.runner
	for _press: int in int(params.get("presses", 0.0) as float):
		runner.advance()
	DialogueStage.current(get_tree()).screen.show_now()
